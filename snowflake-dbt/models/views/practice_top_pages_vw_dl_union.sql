{{ config(materialized='view') }}

SELECT
  traffic_date,
  practice_name,
  url_text,
  page_type,
  practice_traffic_type,
  Page_Name as page_name,
  page_view_count,
  visitor_count,
  visit_count,
  total_time_spent_count
FROM {{ ref('practice_top_pages_vw_dl') }}
WHERE traffic_date IN (
  SELECT DISTINCT date
  FROM {{ ref('web_load_control_file') }}
)
UNION
SELECT
  date AS traffic_date,
  section AS practice_name,
  url AS url_text,
  CASE WHEN page_type = 'Blog post' THEN 'Blog Post' ELSE page_type END AS page_type,
  traffic_type AS practice_traffic_type,
  page_name AS page_name,
  page_views AS page_view_count,
  unique_visitors AS visitor_count,
  visits AS visit_count,
  total_time_spent AS total_time_spent_count
FROM {{ ref('productinsights_practice_top_pages') }}
WHERE NOT (
  date IN (
    SELECT DISTINCT date
    FROM {{ ref('web_load_control_file') }}
  )
)
