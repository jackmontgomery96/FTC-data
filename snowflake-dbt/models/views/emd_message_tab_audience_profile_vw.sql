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
        eadata.link_name,
        eadata.link_url_without_parameter_text,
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
      AND eadata.action_event_date >= '2024-01-01'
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
        email_address_text,
        link_name,
        link_url_without_parameter_text,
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
    GROUP BY message_name, message_identifier, deployment_identifier, email_address_text, link_name, link_url_without_parameter_text
),

email_info_metrics AS (
    SELECT
        ea.message_name,
        ea.message_identifier,
        ea.deployment_identifier,
        ea.email_address_text,
        ea.link_name,
        ea.link_url_without_parameter_text,
        ei.email_send_date,
        ea.tag_m_text,
        ea.subject_line_text,
        ea.campaign_name,
        ea.mct_category_name        AS mct_category_name,
        ea.mct_email_sub_category   AS mct_email_sub_category,
        ea.mct_campaign_identifier  AS mct_campaign_identifier,
        ea.eadata_campaign_identifier AS eadata_campaign_identifier,
        ea.unique_open_count,
        ea.open_count,
        ea.click_count,
        ea.unique_click_count,
        ea.deliver_count,
        ea.unique_deliver_count,
        ea.spam_count,
        ea.unique_spam_count,
        ea.isp_unsub_count,
        ea.email_link_unsub_count,
        ea.undeliver_unsub_count
    FROM email_agg ea
    INNER JOIN (
        SELECT *
        FROM email_info
        WHERE rtm_flag = 0
    ) ei
      ON ea.message_identifier = ei.message_identifier --check this
     AND ea.deployment_identifier = ei.deployment_identifier
    WHERE ea.tag_m_text NOT ILIKE '%n48%'
      AND ea.tag_m_text <> ''
      AND ea.tag_m_text <> 'n01;promo'
      AND ea.tag_m_text <> 'n32;rethink'
      --AND CAST(ei.email_send_date AS DATE) <= DATEADD(day, -1, DATE_TRUNC('month', CURRENT_DATE)) -- since its daily
      AND ei.subject_line_text NOT ILIKE '%[#assign%'
      
),

campaign_info AS (
SELECT a.*,
SPLIT_PART(a.mct_campaign_identifier, '-', 2) AS channel_code,
SPLIT_PART(a.mct_campaign_identifier, '-', 3) AS sub_channel_code,
SPLIT_PART(a.mct_campaign_identifier, '-', 4) AS sponsor_code,
SPLIT_PART(a.mct_campaign_identifier, '-', 5) AS sender_code,
SPLIT_PART(a.mct_campaign_identifier, '-', 6) AS location_code,
SPLIT_PART(a.mct_campaign_identifier, '-', 8) AS creative_code,
ch.value     AS channel_name,
sub.value    AS sub_channel_name,
sp.value     AS sponsor_name,
se.value     AS sender_name,
loc.value    AS location_name
FROM email_info_metrics a
LEFT JOIN {{ ref('emd_cid_code_value_mapping') }} ch
    ON ch.code = SPLIT_PART(a.mct_campaign_identifier, '-', 2)
   AND ch.type_name = 'Channel'

LEFT JOIN {{ ref('emd_cid_code_value_mapping') }} sub
    ON sub.code = SPLIT_PART(a.mct_campaign_identifier, '-', 3)
   AND sub.type_name = 'Sub - Channel'

LEFT JOIN {{ ref('emd_cid_code_value_mapping') }} sp
    ON sp.code = SPLIT_PART(a.mct_campaign_identifier, '-', 4)
   AND sp.type_name = 'Sponsor'

LEFT JOIN {{ ref('emd_cid_code_value_mapping') }} se
    ON se.code = SPLIT_PART(a.mct_campaign_identifier, '-', 5)
   AND se.type_name = 'Sender'

LEFT JOIN {{ ref('emd_cid_code_value_mapping') }} loc
    ON loc.code = SPLIT_PART(a.mct_campaign_identifier, '-', 6)
   AND loc.type_name = 'Location'
)
select 
    us.job_title_name,
    us.country_name,
    us.business_function_identifier,
    bf.description business_function,
    us.company_name,
    ci.* from campaign_info ci
LEFT JOIN user_subscription us on ci.email_address_text = us.email_text
LEFT JOIN subscription_business_function_country_mapping bf ON (us.business_function_identifier = bf.code) AND (bf.type = 'BusinessFunction')
