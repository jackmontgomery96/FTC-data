create or replace dynamic table AUDIENCE_INSIGHTS_13867_PROD_DB.AIA_DATALAKE.EMD_MESSAGE_TAB_EMAIL_LINK(
	MESSAGE_NAME,
	MESSAGE_IDENTIFIER,
	DEPLOYMENT_IDENTIFIER,
	EMAIL_SEND_DATE,
	FIRST_EMAIL_SEND_DATE,
	TAG_M_TEXT,
	LINK_NAME,
	LINK_URL_WITHOUT_PARAMETER_TEXT,
	SUBJECT_LINE_TEXT,
	CAMPAIGN_NAME,
	MCT_CATEGORY_NAME,
	MCT_EMAIL_SUB_CATEGORY,
	MCT_CAMPAIGN_IDENTIFIER,
	CLICK_COUNT,
	CLICK_COUNT_PERCENTAGE,
	UNIQUE_CLICK_COUNT,
	TOTAL_DISTINCT_CUSTOMER_KEY_IDENTIFIER,
	UNIQUE_CLICK_COUNT_PERCENTAGE,
	DELIVER_COUNT,
	UNIQUE_DELIVER_COUNT,
	CHANNEL_CODE,
	SUB_CHANNEL_CODE,
	SPONSOR_CODE,
	SENDER_CODE,
	LOCATION_CODE,
	CREATIVE_CODE,
	CHANNEL_NAME,
	SUB_CHANNEL_NAME,
	SPONSOR_NAME,
	SENDER_NAME,
	LOCATION_NAME,
	OVERALL_GLOBAL_READS,
	OVERALL_INSIGHTS_READS,
	CL_INSIGHTS_READS,
	CL_GLOBAL_READS
) target_lag = '1 day' refresh_mode = AUTO initialize = ON_CREATE warehouse = AUDIENCE_INSIGHTS_13867_DWH_WH_PROD_WH_L_WH
 as
WITH mct_dedup AS (
    SELECT
        deployment_identifier,
        MAX(email_category)      AS email_category,
        MAX(email_sub_category)  AS email_sub_category,
        MAX(campaign_identifier) AS campaign_identifier
    FROM EMD_MESSAGE_TO_CAMPAIGN_MAPPING_VW
    GROUP BY deployment_identifier
),

email_activity AS (
    SELECT
        e.message_identifier,
        e.deployment_identifier,
        e.customer_key_identifier,
        e.message_name,
        e.tag_m_text,
        e.subject_line_text,
        e.link_name,
        e.link_url_without_parameter_text,
        e.action_type_name,
        d.email_category      AS mct_category_name,
        d.email_sub_category  AS mct_email_sub_category,
        d.campaign_identifier AS mct_campaign_identifier,

        /* dotcom clicks */
        CASE
            WHEN e.action_type_name = 'Click'
             AND LOWER(COALESCE(e.link_url_without_parameter_text, '')) LIKE '%https://www.mckinsey.com%'
            THEN e.link_url_without_parameter_text
        END AS dotcom_link_url_without_param
    FROM email_activity_data e
    LEFT JOIN mct_dedup d
      ON e.deployment_identifier = d.deployment_identifier
    WHERE TRIM(LOWER(e.action_type_name)) <> 'botopen'
      AND e.action_event_date >= '2024-01-01'
      AND e.subject_line_text NOT ILIKE '%[#assign%'
      AND LOWER(COALESCE(e.link_name, '')) NOT LIKE '%ghost_%'
),

/* Link-level agg (clicks stay link-grain) */
email_agg AS (
    SELECT
        message_name,
        message_identifier,
        deployment_identifier,
        link_name,
        link_url_without_parameter_text,
        MAX(tag_m_text)           AS tag_m_text,
        MAX(subject_line_text)    AS subject_line_text,
        MAX(SPLIT_PART(mct_campaign_identifier, '-', 1)) AS campaign_name,
        MAX(mct_category_name)    AS mct_category_name,
        MAX(mct_email_sub_category) AS mct_email_sub_category,
        MAX(mct_campaign_identifier) AS mct_campaign_identifier,

        SUM(IFF(action_type_name = 'Click', 1, 0)) AS click_count,
        COUNT(DISTINCT IFF(action_type_name = 'Click', customer_key_identifier, NULL)) AS unique_click_count
    FROM email_activity
    GROUP BY message_name, message_identifier, deployment_identifier, link_name, link_url_without_parameter_text
),

/* Apply email_info filters */
email_info_metrics AS (
    SELECT
        ea.*,
        ei.email_send_date
    FROM email_agg ea
    JOIN email_info_daily ei
      ON ea.message_identifier = ei.message_identifier
     AND ea.deployment_identifier = ei.deployment_identifier
    WHERE 
      ei.subject_line_text NOT ILIKE '%[#assign%'
),

/* Message-level delivered metrics (Delivered is NOT link-grain) */
delivery_by_deployment_message AS (
    SELECT
        e.deployment_identifier,
        e.message_identifier,
        e.message_name,
        SUM(IFF(e.action_type_name = 'Delivered', 1, 0)) AS deliver_count,
        COUNT(DISTINCT IFF(e.action_type_name = 'Delivered', e.customer_key_identifier, NULL)) AS unique_deliver_count
    FROM email_activity e
    JOIN email_info_daily ei
      ON e.message_identifier = ei.message_identifier
     AND e.deployment_identifier = ei.deployment_identifier
    WHERE 
      ei.subject_line_text NOT ILIKE '%[#assign%'
    GROUP BY e.deployment_identifier, e.message_identifier, e.message_name
),

/* Distinct clickers per deployment+message (as you already had) */
deployment_message_total_distinct_clicks AS (
    SELECT
        e.deployment_identifier,
        e.message_name,
        COUNT(DISTINCT e.customer_key_identifier) AS total_distinct_customer_key_identifier
    FROM email_activity e
    JOIN email_info_daily ei
      ON e.message_identifier = ei.message_identifier
     AND e.deployment_identifier = ei.deployment_identifier
    WHERE e.action_type_name = 'Click'
      AND ei.subject_line_text NOT ILIKE '%[#assign%'
    GROUP BY e.deployment_identifier, e.message_name
),

traffic_by_deploy_day AS (
    SELECT
        tr.deployment_id_epsilon_evar_id AS deployment_identifier,
        tr.url_non_parameters_evar_text,
        tr.dt,
        tr.global_reads AS overall_global_reads,
        tr.insight_reads AS overall_insights_reads,
        com.com_insights_reads,
        com.com_global_reads,
        cl.cl_insights_reads,
        cl.cl_global_reads
    FROM emd_link_traffic_data_vw tr
    LEFT JOIN emd_link_cl_all_data_traffic_vw cl
      ON tr.deployment_id_epsilon_evar_id = cl.deployment_id_epsilon_evar_id
     AND tr.url_non_parameters_evar_text = cl.url_non_parameters_evar_text
     AND tr.dt = cl.dt
    LEFT JOIN emd_link_com_all_data_traffic_vw com
      ON tr.deployment_id_epsilon_evar_id = com.deployment_id_epsilon_evar_id
     AND tr.url_non_parameters_evar_text = com.url_non_parameters_evar_text
     AND tr.dt = com.dt
),

deployment_lookup AS (
    SELECT
        deployment_identifier,
        MAX(link_name) AS link_name,
        MAX(link_url_without_parameter_text) AS link_url_without_parameter_text,
        MAX(tag_m_text)                 AS tag_m_text,
        MAX(subject_line_text)          AS subject_line_text,
        MAX(message_name)              AS message_name,
        MAX(message_identifier)        AS message_identifier,
        MAX(SPLIT_PART(mct_campaign_identifier, '-', 1)) AS campaign_name,
        MAX(mct_category_name)          AS mct_category_name,
        MAX(mct_email_sub_category)     AS mct_email_sub_category,
        MAX(mct_campaign_identifier)    AS mct_campaign_identifier
    FROM email_info_metrics
    GROUP BY deployment_identifier
),

base_raw AS (
    SELECT
      COALESCE(e.message_name, dl.message_name) AS message_name,
      COALESCE(e.message_identifier, dl.message_identifier, '') AS message_identifier,
      COALESCE(t.deployment_identifier, e.deployment_identifier) AS deployment_identifier,
      COALESCE(t.dt, e.email_send_date) AS email_send_date,
      COALESCE(e.link_name, dl.link_name, '') AS link_name,

      COALESCE(
        e.link_url_without_parameter_text,
        t.url_non_parameters_evar_text,
        dl.link_url_without_parameter_text,
        ''
      ) AS link_url_without_parameter_text,

      COALESCE(e.tag_m_text, dl.tag_m_text, '') AS tag_m_text,
      COALESCE(e.subject_line_text, dl.subject_line_text, '') AS subject_line_text,
      COALESCE(e.campaign_name, dl.campaign_name, '') AS campaign_name,
      COALESCE(e.mct_category_name, dl.mct_category_name, '') AS mct_category_name,
      COALESCE(e.mct_email_sub_category, dl.mct_email_sub_category, '') AS mct_email_sub_category,
      COALESCE(dl.mct_campaign_identifier, e.mct_campaign_identifier) AS mct_campaign_identifier,

      /* click metrics remain link-grain */
      COALESCE(e.click_count, 0) AS click_count,
      COALESCE(e.unique_click_count, 0) AS unique_click_count,

      /* delivered metrics come from message-grain */
      COALESCE(dbm.deliver_count, 0) AS deliver_count,
      COALESCE(dbm.unique_deliver_count, 0) AS unique_deliver_count,

      /* campaign code splits (keep all columns) */
      SPLIT_PART(COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier), '-', 2) AS channel_code,
      SPLIT_PART(COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier), '-', 3) AS sub_channel_code,
      SPLIT_PART(COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier), '-', 4) AS sponsor_code,
      SPLIT_PART(COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier), '-', 5) AS sender_code,
      SPLIT_PART(COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier), '-', 6) AS location_code,
      SPLIT_PART(COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier), '-', 8) AS creative_code,

      /* traffic metrics */
      t.overall_global_reads,
      t.overall_insights_reads,
      t.com_insights_reads,
      t.com_global_reads,
      t.cl_insights_reads,
      t.cl_global_reads,

      /* dedup traffic to avoid inflated reads */
      ROW_NUMBER() OVER (
        PARTITION BY
          COALESCE(t.deployment_identifier, e.deployment_identifier),
          COALESCE(t.dt, e.email_send_date),
          LOWER(COALESCE(t.url_non_parameters_evar_text, e.link_url_without_parameter_text, dl.link_url_without_parameter_text, ''))
        ORDER BY COALESCE(e.link_name, dl.link_name, '')
      ) AS rn_traffic_grain

    FROM traffic_by_deploy_day t
    FULL JOIN email_info_metrics e
      ON e.deployment_identifier = t.deployment_identifier
     AND LOWER(e.link_url_without_parameter_text) = LOWER(t.url_non_parameters_evar_text)
     AND e.email_send_date = t.dt

    FULL JOIN deployment_lookup dl
      ON dl.deployment_identifier = COALESCE(t.deployment_identifier, e.deployment_identifier)
     AND LOWER(dl.link_url_without_parameter_text) = LOWER(COALESCE(t.url_non_parameters_evar_text, e.link_url_without_parameter_text))

    LEFT JOIN delivery_by_deployment_message dbm
      ON dbm.deployment_identifier = COALESCE(t.deployment_identifier, e.deployment_identifier)
     AND dbm.message_identifier    = COALESCE(e.message_identifier, dl.message_identifier)
     AND dbm.message_name          = COALESCE(e.message_name, dl.message_name)
),

base AS (
  SELECT
    message_name,
    message_identifier,
    deployment_identifier,
    email_send_date,
    link_name,
    link_url_without_parameter_text,
    tag_m_text,
    subject_line_text,
    campaign_name,
    mct_category_name,
    mct_email_sub_category,
    mct_campaign_identifier,

    click_count,
    unique_click_count,
    deliver_count,
    unique_deliver_count,

    channel_code,
    sub_channel_code,
    sponsor_code,
    sender_code,
    location_code,
    creative_code,

    /* keep traffic only once per (deployment, url, dt) */
    IFF(rn_traffic_grain = 1, overall_global_reads, 0)      AS overall_global_reads,
    IFF(rn_traffic_grain = 1, overall_insights_reads, 0)    AS overall_insights_reads,
    IFF(rn_traffic_grain = 1, com_insights_reads, 0)        AS com_insights_reads,
    IFF(rn_traffic_grain = 1, com_global_reads, 0)          AS com_global_reads,
    IFF(rn_traffic_grain = 1, cl_insights_reads, 0)         AS cl_insights_reads,
    IFF(rn_traffic_grain = 1, cl_global_reads, 0)           AS cl_global_reads
  FROM base_raw
),

intermediate_cte AS (
    SELECT
        b.message_name              AS message_name,
        b.message_identifier        AS message_identifier,
        b.deployment_identifier     AS deployment_identifier,
        b.email_send_date           AS email_send_date,
        MIN(b.email_send_date) OVER (PARTITION BY b.deployment_identifier) AS first_email_send_date,
        b.tag_m_text                AS tag_m_text,
        b.link_name                 AS link_name,
        b.link_url_without_parameter_text AS link_url_without_parameter_text,
        b.subject_line_text         AS subject_line_text,
        b.campaign_name             AS campaign_name,
        b.mct_category_name         AS mct_category_name,
        b.mct_email_sub_category    AS mct_email_sub_category,
        b.mct_campaign_identifier   AS mct_campaign_identifier,

        b.click_count               AS click_count,
        b.click_count * 1.0 / NULLIF(SUM(b.click_count) OVER (PARTITION BY b.deployment_identifier, b.message_name), 0) AS click_count_percentage,
        b.unique_click_count        AS unique_click_count,
        mtd.total_distinct_customer_key_identifier,
        b.unique_click_count * 1.0 / NULLIF(mtd.total_distinct_customer_key_identifier, 0) AS unique_click_count_percentage,

        b.deliver_count             AS deliver_count,
        b.unique_deliver_count      AS unique_deliver_count,

        b.channel_code              AS channel_code,
        b.sub_channel_code          AS sub_channel_code,
        b.sponsor_code              AS sponsor_code,
        b.sender_code               AS sender_code,
        b.location_code             AS location_code,
        b.creative_code             AS creative_code,

        COALESCE(ch.value, '')      AS channel_name,
        COALESCE(sub.value, '')     AS sub_channel_name,
        COALESCE(sp.value, '')      AS sponsor_name,
        COALESCE(se.value, '')      AS sender_name,
        COALESCE(loc.value, '')     AS location_name,

        COALESCE(b.overall_global_reads , 0)    AS overall_global_reads,
        COALESCE(b.overall_insights_reads , 0)  AS overall_insights_reads,
        COALESCE(b.cl_insights_reads , 0)       AS cl_insights_reads,
        COALESCE(b.cl_global_reads , 0)         AS cl_global_reads
    FROM base b
    LEFT JOIN deployment_message_total_distinct_clicks mtd
      ON b.deployment_identifier = mtd.deployment_identifier
     AND b.message_name = mtd.message_name
    LEFT JOIN emd_cid_code_value_mapping ch
      ON ch.code = b.channel_code AND ch.type_name = 'Channel'
    LEFT JOIN emd_cid_code_value_mapping sub
      ON sub.code = b.sub_channel_code AND sub.type_name = 'Sub - Channel'
    LEFT JOIN emd_cid_code_value_mapping sp
      ON sp.code = b.sponsor_code AND sp.type_name = 'Sponsor'
    LEFT JOIN emd_cid_code_value_mapping se
      ON se.code = b.sender_code AND se.type_name = 'Sender'
    LEFT JOIN emd_cid_code_value_mapping loc
      ON loc.code = b.location_code AND loc.type_name = 'Location'
    WHERE b.deployment_identifier IS NOT NULL
      AND b.deployment_identifier <> ''
      -- AND b.tag_m_text IS NOT NULL
      -- AND b.tag_m_text <> ''
)

SELECT ic.*
FROM intermediate_cte ic;
