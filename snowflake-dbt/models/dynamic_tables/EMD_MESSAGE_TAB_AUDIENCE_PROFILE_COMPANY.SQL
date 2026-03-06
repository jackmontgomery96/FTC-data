create or replace dynamic table AUDIENCE_INSIGHTS_13867_PROD_DB.AIA_DATALAKE.EMD_MESSAGE_TAB_AUDIENCE_PROFILE_COMPANY(
	DEPLOYMENT_IDENTIFIER,
	MESSAGE_NAME,
	EMAIL_SEND_DATE,
	COMPANY_NAME,
	TAG_M_TEXT,
	SUBJECT_LINE_TEXT,
	CAMPAIGN_NAME,
	MCT_CATEGORY_NAME,
	MCT_EMAIL_SUB_CATEGORY,
	EADATA_CAMPAIGN_IDENTIFIER,
	DELIVERED_COUNT,
	UNIQUE_CLICK_COUNT,
	UNIQUE_OPEN_COUNT,
	OVERALL_GLOBAL_READS,
	OVERALL_INSIGHTS_READS,
	COM_INSIGHTS_READS,
	COM_GLOBAL_READS,
	CL_INSIGHTS_READS,
	CL_GLOBAL_READS
) target_lag = '1 day' refresh_mode = AUTO initialize = ON_CREATE warehouse = AUDIENCE_INSIGHTS_13867_DWH_WH_PROD_WH_L_WH
 as
WITH email_activity_filtered AS (
    SELECT
        eadata.message_identifier,
        eadata.deployment_identifier,
        eadata.customer_key_identifier,
        eadata.message_name,
        LOWER(eadata.email_address_text)              AS email_address_text_lc,
        eadata.action_event_date,
        eadata.tag_m_text,
        eadata.subject_line_text,
        eadata.action_type_name,
        mct.EMAIL_CATEGORY                             AS mct_category_name,
        mct.EMAIL_SUB_CATEGORY                         AS mct_email_sub_category,
        mct.CAMPAIGN_IDENTIFIER                        AS mct_campaign_identifier,
        SPLIT_PART(mct.CAMPAIGN_IDENTIFIER, '-', 1)    AS campaign_name
    FROM email_activity_data AS eadata
    LEFT JOIN emd_message_to_campaign_mapping_vw mct
        ON eadata.deployment_identifier = mct.deployment_identifier
    WHERE TRIM(LOWER(eadata.action_type_name)) <> 'botopen'
      AND eadata.action_event_date >= '2024-01-01'
      AND eadata.subject_line_text NOT ILIKE '%[#assign%'
      AND (
            eadata.link_name IS NULL
            OR eadata.link_name = ''
            OR LOWER(eadata.link_name) NOT LIKE '%ghost_%'
          )
),

email_info_filtered AS (
    SELECT
        message_identifier,
        deployment_identifier,
        email_send_date,
        subject_line_text
    FROM email_info_daily
    WHERE 
    -- rtm_flag = 0 AND 
    subject_line_text NOT ILIKE '%[#assign%'
),

recipient_metrics AS (
    SELECT
        ea.message_name,
        ea.message_identifier,
        ea.deployment_identifier,
        ea.email_address_text_lc,
        ei.email_send_date,
        MAX(ea.tag_m_text)                   AS tag_m_text,
        MAX(ea.subject_line_text)            AS subject_line_text,
        MAX(ea.campaign_name)                AS campaign_name,
        MAX(ea.mct_category_name)            AS mct_category_name,
        MAX(ea.mct_email_sub_category)       AS mct_email_sub_category,
        MAX(ea.mct_campaign_identifier)      AS mct_campaign_identifier,

        SUM(IFF(ea.action_type_name = 'Delivered', 1, 0))              AS deliver_count,
        SUM(IFF(ea.action_type_name = 'Open', 1, 0))                   AS open_count,
        SUM(IFF(ea.action_type_name = 'Click', 1, 0))                  AS click_count,
        SUM(IFF(ea.action_type_name = 'SpamComplaint', 1, 0))          AS spam_count,
        SUM(IFF(ea.action_type_name = 'ISPLinkUnsubscribe', 1, 0))     AS isp_unsub_count,
        SUM(IFF(ea.action_type_name = 'EmailLinkUnsubscribe', 1, 0))   AS email_link_unsub_count,
        SUM(IFF(ea.action_type_name = 'Undelivered', 1, 0))            AS undeliver_unsub_count,

        COUNT(DISTINCT IFF(ea.action_type_name = 'Delivered', ea.customer_key_identifier, NULL)) AS unique_deliver_count,
        COUNT(DISTINCT IFF(ea.action_type_name = 'Open', ea.customer_key_identifier, NULL))      AS unique_open_count,
        COUNT(DISTINCT IFF(ea.action_type_name = 'Click', ea.customer_key_identifier, NULL))     AS unique_click_count,
        COUNT(DISTINCT IFF(ea.action_type_name = 'SpamComplaint', ea.customer_key_identifier, NULL)) AS unique_spam_count
    FROM email_activity_filtered ea
    INNER JOIN email_info_filtered ei
        ON ea.message_identifier = ei.message_identifier
       AND ea.deployment_identifier = ei.deployment_identifier
    -- WHERE 
    --      ea.tag_m_text NOT ILIKE '%n48%'
    --   AND ea.tag_m_text <> ''
    --   AND ea.tag_m_text <> 'n01;promo'
    --   AND ea.tag_m_text <> 'n32;rethink'
    GROUP BY
        ea.message_name,
        ea.message_identifier,
        ea.deployment_identifier,
        ea.email_address_text_lc,
        ei.email_send_date
),

user_sub_latest AS (
    SELECT
        LOWER(email_text) AS email_text_lc,
        job_title_name,
        country_name,
        business_function_identifier,
        company_name
    FROM user_subscription
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY user_identifier
        ORDER BY etl_load_timestamp DESC
    ) = 1
),

user_sub_enriched AS (
    SELECT
        us.company_name,
        rm.*
    FROM recipient_metrics rm
    LEFT JOIN user_sub_latest us
        ON rm.email_address_text_lc = us.email_text_lc
),

final_email_agg AS (
    SELECT
        company_name,
        message_name,
        email_send_date,
        tag_m_text,
        subject_line_text,
        campaign_name,
        mct_category_name,
        mct_email_sub_category,
        mct_campaign_identifier,
        deployment_identifier,
        SUM(deliver_count)      AS delivered_count,
        SUM(unique_click_count) AS unique_click_count,
        SUM(unique_open_count)  AS unique_open_count
    FROM user_sub_enriched
    GROUP BY
        company_name,
        message_name,
        email_send_date,
        tag_m_text,
        subject_line_text,
        campaign_name,
        mct_category_name,
        mct_email_sub_category,
        mct_campaign_identifier,
        deployment_identifier
),

traffic_by_deploy_day AS (
    SELECT
        tr.dt,
        tr.deployment_id_epsilon_evar_id AS deployment_identifier,
        tr.company_name,
        SUM(tr.global_reads)             AS overall_global_reads,
        SUM(tr.insight_reads)            AS overall_insights_reads,
        SUM(tr.com_global_reads)         AS com_global_reads,
        SUM(tr.com_insights_reads)       AS com_insights_reads,
        SUM(cl.cl_insights_reads)        AS cl_insights_reads,
        SUM(cl.cl_global_reads)          AS cl_global_reads
    FROM EMD_CAMPAIGN_PROFILE_TRAFFIC_DATA_VW tr
    LEFT JOIN EMD_CAMPAIGN_PROFILE_CL_ALL_DATA_TRAFFIC_VW cl
        ON tr.deployment_id_epsilon_evar_id = cl.deployment_id_epsilon_evar_id
       AND tr.dt = cl.dt
       AND tr.job_title_name = cl.job_title_name
       AND tr.country_name = cl.country_name
       AND tr.company_name = cl.company_name
       AND tr.business_function = cl.business_function
    GROUP BY
        tr.dt,
        tr.deployment_id_epsilon_evar_id,
        tr.company_name
),

deployment_lookup AS (
    SELECT
        deployment_identifier,
        MAX(tag_m_text)                 AS tag_m_text,
        MAX(subject_line_text)          AS subject_line_text,
        MAX(campaign_name)              AS campaign_name,
        MAX(mct_category_name)          AS mct_category_name,
        MAX(mct_email_sub_category)     AS mct_email_sub_category,
        MAX(mct_campaign_identifier) AS mct_campaign_identifier,
        MAX(company_name)               AS company_name,
        MAX(message_name)               AS message_name
    FROM final_email_agg
    GROUP BY deployment_identifier
),

/* Build final dataset first */
base_result AS (
    SELECT
        COALESCE(fea.deployment_identifier, t.deployment_identifier) AS deployment_identifier,
        COALESCE(fea.message_name, dl.message_name)                  AS message_name,
        COALESCE(fea.email_send_date, t.dt)                          AS email_send_date,
        COALESCE(fea.company_name, t.company_name)                  AS company_name,
        COALESCE(fea.tag_m_text, dl.tag_m_text)                      AS tag_m_text,
        COALESCE(fea.subject_line_text, dl.subject_line_text)        AS subject_line_text,
        COALESCE(fea.campaign_name, dl.campaign_name)                AS campaign_name,
        COALESCE(fea.mct_category_name, dl.mct_category_name)        AS mct_category_name,
        COALESCE(fea.mct_email_sub_category, dl.mct_email_sub_category) AS mct_email_sub_category,
        COALESCE(dl.mct_campaign_identifier, fea.mct_campaign_identifier) AS eadata_campaign_identifier,
        COALESCE(fea.delivered_count, 0)      AS delivered_count,
        COALESCE(fea.unique_click_count, 0)   AS unique_click_count,
        COALESCE(fea.unique_open_count, 0)    AS unique_open_count,
        COALESCE(t.overall_global_reads, 0)   AS overall_global_reads,
        COALESCE(t.overall_insights_reads, 0) AS overall_insights_reads,
        COALESCE(t.com_insights_reads, 0)     AS com_insights_reads,
        COALESCE(t.com_global_reads, 0)       AS com_global_reads,
        COALESCE(t.cl_insights_reads, 0)      AS cl_insights_reads,
        COALESCE(t.cl_global_reads, 0)        AS cl_global_reads
    FROM traffic_by_deploy_day t
    FULL OUTER JOIN final_email_agg fea
        ON fea.deployment_identifier = t.deployment_identifier
       AND fea.email_send_date = t.dt
       AND fea.company_name = t.company_name
    LEFT JOIN deployment_lookup dl
        ON dl.deployment_identifier = COALESCE(fea.deployment_identifier, t.deployment_identifier)
),

/* Pick top 500 distinct companies (by total delivered_count across all rows) */
top_500_companies AS (
    SELECT
        company_name,
        SUM(delivered_count) AS delivered_sum
    FROM base_result
    GROUP BY company_name
    QUALIFY ROW_NUMBER() OVER (ORDER BY delivered_sum DESC, company_name) <= 500
)

SELECT b.*
FROM base_result b
JOIN top_500_companies tc
  ON b.company_name = tc.company_name
WHERE deployment_identifier is not null and deployment_identifier <> '' 
-- and tag_m_text is not null and TAG_M_TEXT <> '';
;
