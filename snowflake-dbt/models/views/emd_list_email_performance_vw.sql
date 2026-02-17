{{ config(materialized='view') }}

WITH email AS (
    SELECT
        message_identifier,
        deployment_identifier,
        customer_key_identifier,
        message_name,
        email_address_text,
        action_event_date,
        tag_m_text,
        subject_line_text,
        CASE 
            WHEN tag_m_text LIKE '%guides-excelling%' OR tag_m_text LIKE '%guide-excelling%' 
            THEN 'guides-excelling' 
            WHEN tag_m_text LIKE '%guides-probsolving%' OR tag_m_text LIKE '%guide-probsolving%' 
            THEN 'guide-probsolving' 
            ELSE REPLACE(category_name, 'bundles', 'alerts') 
        END AS category_name,
        CASE WHEN action_type_name = 'Click' THEN customer_key_identifier ELSE NULL END AS click_customer_key,
        CASE WHEN action_type_name = 'ISPLinkUnsubscribe' THEN customer_key_identifier ELSE NULL END AS isp_unsub_customer_key,
        CASE WHEN action_type_name = 'Open' THEN customer_key_identifier ELSE NULL END AS open_customer_key,
        CASE WHEN action_type_name = 'EmailLinkUnsubscribe' THEN customer_key_identifier ELSE NULL END AS email_link_unsub_customer_key,
        CASE WHEN action_type_name = 'Delivered' THEN customer_key_identifier ELSE NULL END AS deliver_customer_key,
        CASE WHEN action_type_name = 'SpamComplaint' THEN customer_key_identifier ELSE NULL END AS spam_customer_key,
        CASE WHEN action_type_name = 'Undelivered' THEN customer_key_identifier ELSE NULL END AS undeliver_customer_key
    FROM email_activity_data
    WHERE TRIM(LOWER(action_type_name)) <> 'botopen' 
        AND NOT (subject_line_text LIKE '%[#assign%') 
        AND (NOT (LOWER(link_name) LIKE '%ghost_%') OR LOWER(link_name) IS NULL OR LOWER(link_name) = '')
),

email_agg AS (
    SELECT
        SUBSTR(message_name, 1, 12) AS message_transform_name,
        message_name,
        message_identifier,
        deployment_identifier,
        MAX(tag_m_text) AS tag,
        MAX(subject_line_text) AS subject_line_text,
        MAX(category_name) AS category_name,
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
    FROM email
    GROUP BY message_name, message_identifier, deployment_identifier
),

daily_scorecard AS (
    SELECT
        ea.message_transform_name,
        ei.message_name,
        ea.message_identifier,
        ea.deployment_identifier,
        ei.email_send_Date,
        ei.tag_m_text,
        ei.subject_line_text,
        CASE 
            WHEN ei.tag_m_text LIKE '%guides-excelling%' OR ei.tag_m_text LIKE '%guide-excelling%' 
            THEN 'guides-excelling' 
            WHEN ei.tag_m_text LIKE '%guides-probsolving%' OR ei.tag_m_text LIKE '%guide-probsolving%' 
            THEN 'guide-probsolving' 
            ELSE REPLACE(ei.category_name, 'bundles', 'alerts') 
        END AS category_name,
        (deliver_count + undeliver_unsub_count) AS attempted,
        deliver_count,
        open_count,
        unique_open_count,
        click_count,
        unique_click_count,
        isp_unsub_count,
        spam_count,
        email_link_unsub_count,
        undeliver_unsub_count,
        (isp_unsub_count + email_link_unsub_count) AS total_unsubscribe_count,
        ((isp_unsub_count + email_link_unsub_count) + spam_count) AS optout_count,
        (CAST(unique_click_count AS DECIMAL(15, 7)) / NULLIF(CAST(deliver_count AS DECIMAL(15, 7)), 0) * 100) AS click_rate,
        (CAST(click_count AS DECIMAL(15, 7)) / NULLIF(CAST(deliver_count AS DECIMAL(15, 7)), 0) * 100) AS total_click_rate,
        (CAST(unique_open_count AS DECIMAL(15, 7)) / NULLIF(CAST(deliver_count AS DECIMAL(15, 7)), 0) * 100) AS open_rate,
        (CAST(open_count AS DECIMAL(15, 7)) / NULLIF(CAST(deliver_count AS DECIMAL(15, 7)), 0) * 100) AS total_open_rate
    FROM email_agg ea
    INNER JOIN (
        SELECT *
        FROM email_info
        WHERE rtm_flag = 0
    ) ei 
        ON ea.message_name = ei.message_name 
        AND ea.deployment_identifier = ei.deployment_identifier
    WHERE NOT (ei.tag_m_text LIKE '%n48%') 
        AND ei.tag_m_text <> '' 
        AND ei.tag_m_text <> 'n01;promo' 
        AND ei.tag_m_text <> 'n32;rethink' 
        AND NOT (ei.subject_line_text LIKE '%[#assign%')
),

final_scorecard AS (
    SELECT *
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (PARTITION BY message_identifier, deployment_identifier ORDER BY email_send_date ASC) AS rn
        FROM daily_scorecard
    ) a
    WHERE rn = 1
),

for_campaign_count AS (
    SELECT
        email_send_Date,
        category_name,
        COUNT(DISTINCT message_identifier) AS message_identifier_count
    FROM final_scorecard
    GROUP BY email_send_Date, category_name
),

n_code_mapping AS (
    SELECT DISTINCT
        SPLIT_PART(list, ',', 1) AS list_name,
        business_function,
        UPPER(CASE 
            WHEN ncodes IS NULL OR ncodes = '' OR ncodes = 'alerts' 
            THEN 'ALERTS' 
            ELSE ncodes 
        END) AS N_CODE
    FROM emd_ncodes_mapping_table
    WHERE CASE 
            WHEN ncodes IS NULL OR ncodes = '' OR ncodes = 'alerts' 
            THEN 'ALERTS' 
            ELSE ncodes 
        END NOT IN ('N18', 'N07', 'N13') 
        AND list <> ''
),

final_email_data AS (
    SELECT DISTINCT
        message_transform_name,
        message_name,
        message_identifier,
        deployment_identifier,
        final_scorecard.email_send_Date,
        tag_m_text,
        subject_line_text,
        final_scorecard.category_name,
        n_map.business_function AS email_list,
        n_map.N_CODE,
        attempted,
        deliver_count,
        open_count,
        unique_open_count,
        click_count,
        unique_click_count,
        isp_unsub_count,
        spam_count,
        email_link_unsub_count,
        undeliver_unsub_count,
        total_unsubscribe_count,
        optout_count,
        click_rate,
        total_click_rate,
        open_rate,
        total_open_rate,
        for_campaign_count.message_identifier_count,
        (CAST(total_unsubscribe_count AS DECIMAL(15, 7)) / NULLIF(CAST(deliver_count AS DECIMAL(15, 7)), 0) * 100) AS unsubscribed_rate,
        (CAST(click_rate AS DECIMAL(15, 7)) / NULLIF(CAST(open_rate AS DECIMAL(15, 7)), 0) * 100) AS click_to_open_rate,
        (CAST(optout_count AS DECIMAL(15, 7)) / NULLIF(CAST(deliver_count AS DECIMAL(15, 7)), 0) * 100) AS optout_rate
    FROM final_scorecard
    LEFT JOIN for_campaign_count 
        ON final_scorecard.email_send_Date = for_campaign_count.email_send_Date 
        AND final_scorecard.category_name = for_campaign_count.category_name
    LEFT JOIN n_code_mapping n_map 
        ON SPLIT_PART(final_scorecard.category_name, ',', 1) = n_map.list_name
    WHERE final_scorecard.category_name <> ''
)

SELECT DISTINCT
    COALESCE(f_data.message_transform_name, '') AS message_transform_name,
    COALESCE(f_data.message_name, '') AS message_name,
    COALESCE(f_data.message_identifier, '') AS message_identifier,
    COALESCE(f_data.deployment_identifier, '') AS deployment_identifier,
    COALESCE(f_data.email_send_Date, traffic.dt) AS email_send_Date,
    COALESCE(f_data.tag_m_text, '') AS tag_m_text,
    COALESCE(f_data.subject_line_text, '') AS subject_line_text,
    COALESCE(f_data.category_name, '') AS category_name,
    COALESCE(f_data.email_list, traffic.email_list) AS email_list,
    COALESCE(f_data.N_CODE, '') AS N_CODE,
    COALESCE(f_data.attempted, 0) AS attempted,
    COALESCE(f_data.deliver_count, 0) AS deliver_count,
    COALESCE(f_data.open_count, 0) AS open_count,
    COALESCE(f_data.unique_open_count, 0) AS unique_open_count,
    COALESCE(f_data.click_count, 0) AS click_count,
    COALESCE(f_data.unique_click_count, 0) AS unique_click_count,
    COALESCE(f_data.isp_unsub_count, 0) AS isp_unsub_count,
    COALESCE(f_data.spam_count, 0) AS spam_count,
    COALESCE(f_data.email_link_unsub_count, 0) AS email_link_unsub_count,
    COALESCE(f_data.undeliver_unsub_count, 0) AS undeliver_unsub_count,
    COALESCE(f_data.total_unsubscribe_count, 0) AS total_unsubscribe_count,
    COALESCE(f_data.optout_count, 0) AS optout_count,
    COALESCE(f_data.click_rate, 0) AS click_rate,
    COALESCE(f_data.total_click_rate, 0) AS total_click_rate,
    COALESCE(f_data.open_rate, 0) AS open_rate,
    COALESCE(f_data.total_open_rate, 0) AS total_open_rate,
    COALESCE(f_data.message_identifier_count, 0) AS message_identifier_count,
    COALESCE(f_data.unsubscribed_rate, 0) AS unsubscribed_rate,
    COALESCE(f_data.click_to_open_rate, 0) AS click_to_open_rate,
    COALESCE(f_data.optout_rate, 0) AS optout_rate,
    traffic.global_reads,
    traffic.global_readers,
    traffic.insight_reads,
    traffic.insight_readers,
    traffic.insight_cl_reads,
    traffic.cl_global_reads,
    traffic.com_readers,
    traffic.com_reads
FROM final_email_data f_data
RIGHT JOIN {{ ref('emd_list_performance_deployment_traffic_data_vw') }} traffic 
    ON f_data.email_list = traffic.email_list 
    AND f_data.email_send_Date = traffic.dt
