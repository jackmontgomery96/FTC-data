{{ config(materialized='view') }}

WITH
  date_table AS (
   SELECT
     week_begin_date,
     full_date,
     year
   FROM
     rdl_date_table
   WHERE year >= 2024
   ORDER BY full_date ASC, week_begin_date ASC
) 
, email AS (
   SELECT
     message_identifier,
     deployment_identifier,
     customer_key_identifier,
     message_name,
     email_address_text,
     YEAR(CAST(action_event_date AS DATE)) AS year_y,
     MONTH(CAST(action_event_date AS DATE)) AS month_m,
     tag_m_text,
     subject_line_text,
     category_name,
     CASE WHEN action_type_name = 'Click' THEN customer_key_identifier ELSE NULL END AS click_customer_key,
     CASE WHEN action_type_name = 'ISPLinkUnsubscribe' THEN customer_key_identifier ELSE NULL END AS isp_unsub_customer_key,
     CASE WHEN action_type_name = 'Open' THEN customer_key_identifier ELSE NULL END AS open_customer_key,
     CASE WHEN action_type_name = 'EmailLinkUnsubscribe' THEN customer_key_identifier ELSE NULL END AS email_link_unsub_customer_key,
     CASE WHEN action_type_name = 'Delivered' THEN customer_key_identifier ELSE NULL END AS deliver_customer_key,
     CASE WHEN action_type_name = 'SpamComplaint' THEN customer_key_identifier ELSE NULL END AS spam_customer_key,
     CASE WHEN action_type_name = 'Undelivered' THEN customer_key_identifier ELSE NULL END AS undeliver_customer_key
   FROM
     email_activity_data
   INNER JOIN date_table d ON d.full_date = CAST(action_event_date AS DATE)
   WHERE TRIM(LOWER(action_type_name)) <> 'botopen'
     AND action_event_date >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE))
     AND action_event_date < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE))
     AND NOT subject_line_text LIKE '%[#assign%'
) 
, email_agg AS (
   SELECT
     SUBSTR(message_name, 1, 12) AS message_transform_name,
     message_name,
     deployment_identifier,
     year_y,
     month_m,
     MAX(tag_m_text) AS tag,
     MAX(subject_line_text) AS subject_line_text,
     MAX(category_name) AS category_name,
     MAX(message_identifier) AS message_identifier,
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
   FROM
     email
   GROUP BY message_name, year_y, month_m, deployment_identifier
) 
, weekly_scorecard AS (
   SELECT DISTINCT
     ea.message_transform_name,
     ei.message_name,
     ea.message_identifier,
     ea.deployment_identifier,
     ei.email_send_date,
     CONCAT(CAST(ea.year_y AS VARCHAR), '-', CAST(ea.month_m AS VARCHAR)) AS year_month,
     ei.tag_m_text,
     ei.subject_line_text,
     ei.category_name,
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
     ((CAST(unique_click_count AS DECIMAL(15, 7)) / NULLIF(CAST(deliver_count AS DECIMAL(15, 7)), 0)) * 100) AS click_rate,
     ((CAST(click_count AS DECIMAL(15, 7)) / NULLIF(CAST(deliver_count AS DECIMAL(15, 7)), 0)) * 100) AS total_click_rate,
     ((CAST(unique_open_count AS DECIMAL(15, 7)) / NULLIF(CAST(deliver_count AS DECIMAL(15, 7)), 0)) * 100) AS open_rate,
     ((CAST(open_count AS DECIMAL(15, 7)) / NULLIF(CAST(deliver_count AS DECIMAL(15, 7)), 0)) * 100) AS total_open_rate
   FROM
     email_agg ea
   INNER JOIN (
      SELECT *
      FROM
        email_info
      INNER JOIN date_table d ON d.full_date = CAST(email_send_date AS DATE)
      WHERE rtm_flag = 0
   ) ei ON ea.message_name = ei.message_name
      AND ea.year_y = YEAR(CAST(ei.email_send_date AS DATE))
      AND ea.month_m = MONTH(CAST(ei.email_send_date AS DATE))
      AND ea.deployment_identifier = ei.deployment_identifier
   WHERE NOT ei.tag_m_text LIKE '%n48%'
     AND ei.tag_m_text <> ''
     AND ei.tag_m_text <> 'n01;promo'
     AND ei.tag_m_text <> 'n32;rethink'
     AND CAST(ei.email_send_date AS DATE) >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE))
     AND CAST(ei.email_send_date AS DATE) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE))
     AND NOT ei.subject_line_text LIKE '%[#assign%'
) 
, final_scorecard AS (
   SELECT *
   FROM (
      SELECT *,
      ROW_NUMBER() OVER (PARTITION BY message_identifier, year_month, deployment_identifier ORDER BY email_send_date ASC) AS rn
      FROM weekly_scorecard
   ) a
   WHERE rn = 1
) 
SELECT
  ws.*,
  ((CAST(click_rate AS DECIMAL(15, 7)) / NULLIF(CAST(open_rate AS DECIMAL(15, 7)), 0)) * 100) AS click_to_open_rate,
  ((CAST(optout_count AS DECIMAL(15, 7)) / NULLIF(CAST(deliver_count AS DECIMAL(15, 7)), 0)) * 100) AS optout_rate
FROM
  final_scorecard ws
