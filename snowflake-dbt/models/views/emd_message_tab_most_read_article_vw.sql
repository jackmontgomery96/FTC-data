{{ config(materialized='view') }}

WITH email_activity AS (
    SELECT
        eadata.message_identifier,
        eadata.deployment_identifier,
        eadata.customer_key_identifier,
        eadata.message_name,
        eadata.email_address_text,
        eadata.action_event_date,
        eadata.tag_m_text,
        eadata.subject_line_text,
        SPLIT_PART(mct.CAMPAIGN_IDENTIFIER, '-', 1) AS campaign_name,
        mct.EMAIL_CATEGORY           AS mct_category_name,
        mct.EMAIL_SUB_CATEGORY       AS mct_email_sub_category,
        mct.CAMPAIGN_IDENTIFIER      AS mct_campaign_identifier,
        eadata.CAMPAIGN_IDENTIFIER   AS eadata_campaign_identifier,
        CASE WHEN eadata.action_type_name = 'Click' THEN eadata.customer_key_identifier ELSE NULL END AS click_customer_key,
        CASE WHEN eadata.action_type_name = 'ISPLinkUnsubscribe' THEN eadata.customer_key_identifier ELSE NULL END AS isp_unsub_customer_key,
        CASE WHEN eadata.action_type_name = 'Open' THEN eadata.customer_key_identifier ELSE NULL END AS open_customer_key,
        CASE WHEN eadata.action_type_name = 'EmailLinkUnsubscribe' THEN eadata.customer_key_identifier ELSE NULL END AS email_link_unsub_customer_key,
        CASE WHEN eadata.action_type_name = 'Delivered' THEN eadata.customer_key_identifier ELSE NULL END AS deliver_customer_key,
        CASE WHEN eadata.action_type_name = 'SpamComplaint' THEN eadata.customer_key_identifier ELSE NULL END AS spam_customer_key,
        CASE WHEN eadata.action_type_name = 'Undelivered' THEN eadata.customer_key_identifier ELSE NULL END AS undeliver_customer_key
    FROM {{ ref('email_activity_data') }} AS eadata
    LEFT JOIN {{ ref('emd_message_to_campaign_mapping_vw') }} mct
      ON eadata.DEPLOYMENT_IDENTIFIER = mct.DEPLOYMENT_IDENTIFIER
    WHERE TRIM(LOWER(eadata.action_type_name)) <> 'botopen'
      AND eadata.action_event_date >= '2026-01-01'
      AND eadata.subject_line_text NOT ILIKE '%[#assign%'
      AND (
            LOWER(eadata.link_name) NOT LIKE '%ghost_%'
            OR LOWER(eadata.link_name) IS NULL
            OR LOWER(eadata.link_name) = ''
          )
),

email_agg AS (
    SELECT
        SUBSTR(message_name, 1, 12) AS message_transform_name,
        message_name,
        message_identifier,
        deployment_identifier,
        MAX(tag_m_text) AS tag_m_text,
        MAX(subject_line_text) AS subject_line_text,
        MAX(campaign_name) AS campaign_name,
        MAX(mct_category_name) AS mct_category_name,
        MAX(mct_email_sub_category) AS mct_email_sub_category,
        MAX(mct_campaign_identifier) AS mct_campaign_identifier,
        MAX(eadata_campaign_identifier) AS eadata_campaign_identifier,
        COUNT(deliver_customer_key) AS deliver_count,
        COUNT(DISTINCT deliver_customer_key) AS unique_deliver_count,
        COUNT(open_customer_key) AS open_count,
        COUNT(DISTINCT open_customer_key) AS unique_open_count,
        COUNT(spam_customer_key) AS spam_count,
        COUNT(DISTINCT spam_customer_key) AS unique_spam_count,
        COUNT(click_customer_key) AS click_count,
        COUNT(DISTINCT click_customer_key) AS unique_click_count,
        COUNT(isp_unsub_customer_key) AS isp_unsub_count,
        COUNT(email_link_unsub_customer_key) AS email_link_unsub_count,
        COUNT(undeliver_customer_key) AS undeliver_unsub_count
    FROM email_activity
    GROUP BY message_name, message_identifier, deployment_identifier
),

email_info_metrics AS (
    SELECT
        ea.subject_line_text,
        ea.deployment_identifier,
        ei.email_send_date,
        -- produce varchar(10) dt in 'YYYY-MM-DD' format for joining to emd_campaign_com_all_data_vw.dt
        ei.email_send_date AS dt,
        ea.tag_m_text,
        ea.campaign_name,
        ea.mct_category_name AS mct_category_name,
        -- removed ei.campaign_id; prefer mapping columns instead
        COALESCE(ea.mct_campaign_identifier, ea.eadata_campaign_identifier) AS campaign_id,
        ei.subject_line_text AS ei_subject_line_text
    FROM email_agg ea
    INNER JOIN (
        SELECT *
        FROM email_info
        WHERE rtm_flag = 0
    ) ei
      ON ea.message_identifier = ei.message_identifier
     AND ea.deployment_identifier = ei.deployment_identifier
    WHERE ea.tag_m_text NOT ILIKE '%n48%'
      AND ea.tag_m_text <> ''
      AND ea.tag_m_text <> 'n01;promo'
      AND ea.tag_m_text <> 'n32;rethink'
      --AND CAST(ei.email_send_date AS DATE) <= DATEADD(day, -1, DATE_TRUNC('month', CURRENT_DATE)) -- since its daily
      AND ei.subject_line_text NOT ILIKE '%[#assign%'
)

SELECT
  e.*,
  c.com_insights_readers,
  c.com_insights_reads,
  c.com_global_readers,
  c.com_global_reads
FROM email_info_metrics e
LEFT JOIN emd_campaign_com_all_data_traffic_vw c
  ON e.campaign_id = c.campaign_id
  --AND e.dt = c.dt
LIMIT 5
