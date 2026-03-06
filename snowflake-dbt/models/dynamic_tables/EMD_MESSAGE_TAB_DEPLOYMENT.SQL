create or replace dynamic table AUDIENCE_INSIGHTS_13867_PROD_DB.AIA_DATALAKE.EMD_MESSAGE_TAB_DEPLOYMENT(
	MESSAGE_NAME,
	MESSAGE_IDENTIFIER,
	DEPLOYMENT_IDENTIFIER,
	EMAIL_SEND_DATE,
	FIRST_EMAIL_SEND_DATE,
	TAG_M_TEXT,
	SUBJECT_LINE_TEXT,
	CAMPAIGN_NAME,
	MCT_CATEGORY_NAME,
	MCT_EMAIL_SUB_CATEGORY,
	CAMPAIGN_ID,
	UNIQUE_OPEN_COUNT,
	OPEN_COUNT,
	CLICK_COUNT,
	UNIQUE_CLICK_COUNT,
	DELIVER_COUNT,
	UNIQUE_DELIVER_COUNT,
	SPAM_COUNT,
	UNIQUE_SPAM_COUNT,
	ISP_UNSUB_COUNT,
	EMAIL_LINK_UNSUB_COUNT,
	UNDELIVER_UNSUB_COUNT,
	UNIQUE_DOTCOM_URLS_CLICKS,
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
	COM_INSIGHTS_READS,
	COM_GLOBAL_READS,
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
        e.action_type_name,
        d.email_category      AS mct_category_name,
        d.email_sub_category  AS mct_email_sub_category,
        d.campaign_identifier AS mct_campaign_identifier,
        e.campaign_identifier AS eadata_campaign_identifier,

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

email_agg AS (
    SELECT
        message_name,
        message_identifier,
        deployment_identifier,
        MAX(tag_m_text)           AS tag_m_text,
        MAX(subject_line_text)    AS subject_line_text,
        MAX(SPLIT_PART(mct_campaign_identifier, '-', 1)) AS campaign_name,
        MAX(mct_category_name)    AS mct_category_name,
        MAX(mct_email_sub_category) AS mct_email_sub_category,
        MAX(mct_campaign_identifier) AS mct_campaign_identifier,
        MAX(eadata_campaign_identifier) AS eadata_campaign_identifier,

        SUM(IFF(action_type_name = 'Delivered', 1, 0)) AS deliver_count,
        COUNT(DISTINCT IFF(action_type_name = 'Delivered', customer_key_identifier, NULL)) AS unique_deliver_count,

        SUM(IFF(action_type_name = 'Open', 1, 0)) AS open_count,
        COUNT(DISTINCT IFF(action_type_name = 'Open', customer_key_identifier, NULL)) AS unique_open_count,

        SUM(IFF(action_type_name = 'Click', 1, 0)) AS click_count,
        COUNT(DISTINCT IFF(action_type_name = 'Click', customer_key_identifier, NULL)) AS unique_click_count,

        SUM(IFF(action_type_name = 'SpamComplaint', 1, 0)) AS spam_count,
        COUNT(DISTINCT IFF(action_type_name = 'SpamComplaint', customer_key_identifier, NULL)) AS unique_spam_count,

        SUM(IFF(action_type_name = 'ISPLinkUnsubscribe', 1, 0)) AS isp_unsub_count,
        SUM(IFF(action_type_name = 'EmailLinkUnsubscribe', 1, 0)) AS email_link_unsub_count,
        SUM(IFF(action_type_name = 'Undelivered', 1, 0)) AS undeliver_unsub_count,

COUNT(DISTINCT dotcom_link_url_without_param) AS unique_dotcom_urls_clicks
FROM email_activity
    GROUP BY message_name, message_identifier, deployment_identifier
),

email_info_metrics AS (
    SELECT
        ea.*,
        ei.email_send_date,
        /* prefer MCT campaign id if present */
        COALESCE(ea.mct_campaign_identifier, ea.eadata_campaign_identifier) AS campaign_id
    FROM email_agg ea
    JOIN EMAIL_INFO_DAILY ei
      ON ea.message_identifier = ei.message_identifier
     AND ea.deployment_identifier = ei.deployment_identifier
    WHERE 
    -- ei.rtm_flag = 0
      -- AND 
      -- ea.tag_m_text NOT ILIKE '%n48%' AND 
      -- ea.tag_m_text <> ''
      -- AND ea.tag_m_text NOT IN ('n01;promo', 'n32;rethink') AND
      ei.subject_line_text NOT ILIKE '%[#assign%'
),

traffic_by_deploy_day AS (
    SELECT
        tr.deployment_id_epsilon_evar_id AS deployment_identifier,
        tr.dt,
        tr.global_reads AS overall_global_reads,
        tr.insight_reads AS overall_insights_reads,
        com.com_insights_reads,
        com.com_global_reads,
        cl.cl_insights_reads,
        cl.cl_global_reads
    FROM emd_campaign_traffic_data_vw tr
    LEFT JOIN emd_campaign_cl_all_data_traffic_vw cl
      ON tr.deployment_id_epsilon_evar_id = cl.deployment_id_epsilon_evar_id
     AND tr.dt = cl.dt
    LEFT JOIN emd_campaign_com_all_data_traffic_vw com
      ON tr.deployment_id_epsilon_evar_id = com.deployment_id_epsilon_evar_id
     AND tr.dt = com.dt
),

deployment_lookup AS (
    SELECT
        deployment_identifier,
        MAX(tag_m_text)                 AS tag_m_text,
        MAX(subject_line_text)          AS subject_line_text,
        MAX(message_name) as message_name,
        MAX(SPLIT_PART(mct_campaign_identifier, '-', 1)) AS campaign_name,
        MAX(mct_category_name)          AS mct_category_name,
        MAX(mct_email_sub_category)     AS mct_email_sub_category,
        MAX(mct_campaign_identifier)    AS mct_campaign_identifier,
        MAX(eadata_campaign_identifier) AS eadata_campaign_identifier
    FROM email_info_metrics
    GROUP BY deployment_identifier
),

base AS (
    SELECT
        COALESCE(e.message_name, dl.message_name) AS message_name,
        COALESCE(e.message_identifier, '') AS message_identifier,
        COALESCE(t.deployment_identifier,e.deployment_identifier) as deployment_identifier,
        COALESCE(t.dt,e.email_send_date) AS email_send_date,

        COALESCE(e.tag_m_text, dl.tag_m_text, '') AS tag_m_text,
        COALESCE(e.subject_line_text, dl.subject_line_text, '') AS subject_line_text,
        COALESCE(e.campaign_name, dl.campaign_name, '') AS campaign_name,
        COALESCE(e.mct_category_name, dl.mct_category_name, '') AS mct_category_name,
        COALESCE(e.mct_email_sub_category, dl.mct_email_sub_category, '') AS mct_email_sub_category,
        COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier) AS mct_campaign_identifier,
        COALESCE(e.eadata_campaign_identifier, dl.eadata_campaign_identifier) AS eadata_campaign_identifier,

        COALESCE(e.unique_open_count, 0) AS unique_open_count,
        COALESCE(e.open_count, 0) AS open_count,
        COALESCE(e.click_count, 0) AS click_count,
        COALESCE(e.unique_click_count, 0) AS unique_click_count,
        COALESCE(e.deliver_count, 0) AS deliver_count,
        COALESCE(e.unique_deliver_count, 0) AS unique_deliver_count,
        COALESCE(e.spam_count, 0) AS spam_count,
        COALESCE(e.unique_spam_count, 0) AS unique_spam_count,
        COALESCE(e.isp_unsub_count, 0) AS isp_unsub_count,
        COALESCE(e.email_link_unsub_count, 0) AS email_link_unsub_count,
        COALESCE(e.undeliver_unsub_count, 0) AS undeliver_unsub_count,
        COALESCE(e.unique_dotcom_urls_clicks, 0) AS unique_dotcom_urls_clicks,
        SPLIT_PART(COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier), '-', 2) AS channel_code,
        SPLIT_PART(COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier), '-', 3) AS sub_channel_code,
        SPLIT_PART(COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier), '-', 4) AS sponsor_code,
        SPLIT_PART(COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier), '-', 5) AS sender_code,
        SPLIT_PART(COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier), '-', 6) AS location_code,
        SPLIT_PART(COALESCE(e.mct_campaign_identifier, dl.mct_campaign_identifier), '-', 8) AS creative_code,

        t.overall_global_reads,
        t.overall_insights_reads,
        t.com_insights_reads,
        t.com_global_reads,
        t.cl_insights_reads,
        t.cl_global_reads
    FROM traffic_by_deploy_day t
    LEFT JOIN email_info_metrics e
      ON e.deployment_identifier = t.deployment_identifier
     AND e.email_send_date = t.dt
    LEFT JOIN deployment_lookup dl
      ON dl.deployment_identifier = t.deployment_identifier
     
)

SELECT
    b.message_name              AS MESSAGE_NAME,
    b.message_identifier        AS MESSAGE_IDENTIFIER,
    b.deployment_identifier     AS DEPLOYMENT_IDENTIFIER,
    b.email_send_date           AS email_send_date,
    MIN(b.email_send_date) OVER (PARTITION BY b.deployment_identifier) AS FIRST_EMAIL_SEND_DATE,
    b.tag_m_text                AS TAG_M_TEXT,
    b.subject_line_text         AS SUBJECT_LINE_TEXT,
    b.campaign_name             AS CAMPAIGN_NAME,
    b.mct_category_name         AS MCT_CATEGORY_NAME,
    b.mct_email_sub_category    AS MCT_EMAIL_SUB_CATEGORY,
    b.mct_campaign_identifier   AS CAMPAIGN_ID,

    b.unique_open_count         AS UNIQUE_OPEN_COUNT,
    b.open_count                AS OPEN_COUNT,
    b.click_count               AS CLICK_COUNT,
    b.unique_click_count        AS UNIQUE_CLICK_COUNT,
    b.deliver_count             AS DELIVER_COUNT,
    b.unique_deliver_count      AS UNIQUE_DELIVER_COUNT,
    b.spam_count                AS SPAM_COUNT,
    b.unique_spam_count         AS UNIQUE_SPAM_COUNT,
    b.isp_unsub_count           AS ISP_UNSUB_COUNT,
    b.email_link_unsub_count    AS EMAIL_LINK_UNSUB_COUNT,
    b.undeliver_unsub_count     AS UNDELIVER_UNSUB_COUNT,
    b.unique_dotcom_urls_clicks AS unique_dotcom_urls_clicks,

    b.channel_code              AS CHANNEL_CODE,
    b.sub_channel_code          AS SUB_CHANNEL_CODE,
    b.sponsor_code              AS SPONSOR_CODE,
    b.sender_code               AS SENDER_CODE,
    b.location_code             AS LOCATION_CODE,
    b.creative_code             AS CREATIVE_CODE,

    COALESCE(ch.value, '')      AS CHANNEL_NAME,
    COALESCE(sub.value, '')     AS SUB_CHANNEL_NAME,
    COALESCE(sp.value, '')      AS SPONSOR_NAME,
    COALESCE(se.value, '')      AS SENDER_NAME,
    COALESCE(loc.value, '')     AS LOCATION_NAME,
    b.overall_global_reads      AS OVERALL_GLOBAL_READS,
    b.overall_insights_reads    AS OVERALL_INSIGHTS_READS,
    b.com_insights_reads        AS COM_INSIGHTS_READS,
    b.com_global_reads          AS COM_GLOBAL_READS,
    b.cl_insights_reads         AS CL_INSIGHTS_READS,
    b.cl_global_reads           AS CL_GLOBAL_READS
FROM base b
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
WHERE
b.deployment_identifier is not null and b.deployment_identifier <> ''
-- and b.TAG_M_TEXT is not null and b.TAG_M_TEXT <> ''
;
