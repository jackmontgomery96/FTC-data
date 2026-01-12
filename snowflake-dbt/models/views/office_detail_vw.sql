{{ config(materialized='view') }}

SELECT
  dt AS traffic_date,
  Office AS office_name,
  country AS country_name,
  last_touch_marketing_channel_name AS last_touch_channel_name,
  Page_Type_name AS page_type,
  Traffic_Type_Office AS office_traffic_type,
  SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count,
  COUNT(DISTINCT visitor_ID) AS visitor_count,
  COUNT(DISTINCT visits) AS visit_count,
  SUM(pageTime) AS total_time_spent_count,
  SUM(contact_us_start_event_indicator) AS contact_us_start_count,
  SUM(contact_us_complete_event_indicator) AS contact_us_complete_count,
  SUM(social_media_clicks_event_indicator) AS social_media_channel_click_count
FROM
  office_summary
WHERE (office <> '' AND office IS NOT NULL) AND LOWER(site_section_2_name) <> 'alumni'
GROUP BY dt, Office, country, Page_Type_name, Traffic_Type_Office, last_touch_marketing_channel_name;