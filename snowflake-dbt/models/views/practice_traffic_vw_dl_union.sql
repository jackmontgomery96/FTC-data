{{ config(materialized='view') }}

WITH max_date AS (
SELECT
  MAX(date) AS max_control_date
FROM web_load_control_file
)

SELECT
  TO_DATE(date) AS traffic_date,
  section AS practice_name,
  page_views AS page_view_count,
  unique_visitors AS visitor_count,
  visits AS visit_count,
  downloads AS download_count,
  prints AS print_count,
  most_popular_clicks AS most_popular_click_count,
  related_content_clicks AS related_content_click_count,
  disruptor_clicks AS disruptor_click_count,
  social_shares AS social_share_count,
  email_starts AS email_start_count,
  contact_us_starts AS contact_us_start_count,
  contact_us_completes AS contact_us_complete_count,
  social_media_channel_clicks AS social_media_channel_click_count,
  scroll_milestones AS scroll_milestone_count,
  total_time_spent AS total_time_spent_count,
  knowledge_visits AS knowledge_visit_count,
  marcomm_visits AS marcomm_visit_count,
  people_visits AS people_visit_count,
  knowledge_page_views AS knowledge_page_view_count,
  marcomm_page_views AS marcomm_page_view_count,
  people_page_views AS people_view_count
FROM productinsights_practice_traffic
WHERE NOT (
  TO_DATE(date) IN (
    SELECT DISTINCT TO_DATE(date)
    FROM web_load_control_file
  )
)
