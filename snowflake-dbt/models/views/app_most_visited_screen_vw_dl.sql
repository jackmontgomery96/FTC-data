{{ config(materialized='view') }}

WITH first_visit AS (
    SELECT
      MIN(DATE(LEFT(report_suite_time, 10))) AS report_date,
      visitor_id
    FROM app_hit_data
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND LEFT(report_suite_time, 10) >= '2020-01-01'
      AND LEFT(report_suite_time, 10) <= '2024-12-31'
    GROUP BY visitor_id
  ),
  distinct_visitors AS (
    SELECT DISTINCT visitor_id
    FROM app_hit_data
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND visitor_id NOT IN (
        SELECT visitor_id
        FROM first_visit
        WHERE YEAR(report_date) = 2024
      )
  )
SELECT
  LEFT(report_suite_time, 10) AS dt,
  screen_name_evar_text,
  visits
FROM app_hit_data
WHERE exclude_hit = 0
  AND hit_source NOT IN (5, 7, 8, 9)
  AND LEFT(report_suite_time, 10) >= '2020-01-01'
  AND LEFT(report_suite_time, 10) <= '2024-12-31'
  AND visitor_id IN (SELECT visitor_id FROM distinct_visitors)
