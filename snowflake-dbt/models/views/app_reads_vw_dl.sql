{{ config(materialized='view') }}

SELECT
  SUBSTR(report_suite_time, 1, 10) AS dt,
  SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS Page_views
FROM app_hit_data a
WHERE exclude_hit = 0
  AND hit_source NOT IN (5, 7, 8, 9)
  AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
  AND SUBSTR(report_suite_time, 1, 10) <= '2024-12-31'
GROUP BY SUBSTR(report_suite_time, 1, 10);