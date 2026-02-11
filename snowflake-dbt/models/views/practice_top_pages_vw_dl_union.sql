{{ config(materialized='view') }}

SELECT
  traffic_date,
  section AS practice_name,
  url AS url_text,
  CASE WHEN page_type = 'Blog post' THEN 'Blog Post' ELSE page_type END AS Page_Type,
  traffic_type AS practice_traffic_type,
  page_name AS page_name,
  page_views AS page_view_count,
  unique_visitors AS visitor_count,
  visits AS visit_count,
  total_time_spent AS total_time_spent_count
FROM productinsights_practice_top_pages
WHERE NOT (
  date IN (
    SELECT DISTINCT date
    FROM web_load_control_file
  )
)
