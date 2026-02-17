{{ config(materialized='view') }}

SELECT
    traffic_date,
    practice_name,
    country_name,
    last_touch_channel_name,
    page_type,
    practice_traffic_type,
    page_view_count,
    visitor_count,
    visit_count,
    total_time_spent_count,
    contact_us_start_count,
    contact_us_complete_count,
    social_media_channel_click_count
FROM practice_detail_vw_dl
WHERE traffic_date IN (
  SELECT DISTINCT date
  FROM web_load_control_file
)

UNION

SELECT
  date AS traffic_date,
  section AS practice_name,
  country AS country_name,
  last_touch_channel AS last_touch_channel_name,
  CASE WHEN page_type = 'Blog post' THEN 'Blog Post' ELSE page_type END AS Page_Type,
  traffic_type AS practice_traffic_type,
  page_views AS page_view_count,
  unique_visitors AS visitor_count,
  visits AS visit_count,
  total_time_spent AS total_time_spent_count,
  contact_us_starts AS contact_us_start_count,
  contact_us_completes AS contact_us_complete_count,
  social_media_channel_clicks AS social_media_channel_click_count
FROM productinsights_practice_detail
WHERE NOT (date IN (
  SELECT DISTINCT date
  FROM web_load_control_file
))
