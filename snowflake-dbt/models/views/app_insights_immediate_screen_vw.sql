{{ config(materialized='view') }}

WITH first_visit AS (
    SELECT
      MIN(DATE(LEFT(report_suite_time, 10))) AS report_date,
      visitor_id
    FROM app_hit_data
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
    GROUP BY visitor_id
  ),
  distinct_visitors_screen_names AS (
    SELECT
      visitor_id,
      screen_name_evar_text,
      report_suite_time
    FROM app_hit_data
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND LEFT(report_suite_time, 4) = '2024'
      AND visitor_id IN (
        SELECT visitor_id FROM first_visit WHERE YEAR(report_date) = 2024
      )
      AND screen_name_evar_text <> ''
      AND post_evar40 <> ''
  ),
  next_screen AS (
    SELECT
      visitor_id,
      report_suite_time,
      screen_name_evar_text,
      LEAD(screen_name_evar_text, 1) OVER (PARTITION BY visitor_id ORDER BY report_suite_time ASC) AS next_screen
    FROM distinct_visitors_screen_names
    WHERE screen_name_evar_text = 'home0'
  )
SELECT
  visitor_id,
  report_suite_time,
  next_screen
FROM next_screen
WHERE next_screen IS NOT NULL
  AND next_screen <> ''
  AND next_screen <> 'home0'
QUALIFY ROW_NUMBER() OVER (PARTITION BY visitor_id ORDER BY report_suite_time ASC) = 1
