{{ config(materialized='view') }}

WITH filtered_events AS (
    SELECT *
    FROM app_hit_data
    WHERE
      exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND LEFT(report_suite_time, 10) >= '2020-01-01'
  ),
  first_pop_time_per_visit AS (
    SELECT
      visits,
      MIN(report_suite_time) AS first_pop_time
    FROM filtered_events
    WHERE
      post_prop64 IS NOT NULL
      AND TRIM(post_prop64) <> ''
      AND last_touch_channel_name IN ('Deep Link', 'Direct')
      AND post_prop55 = 'push'
    GROUP BY visits
  )
SELECT
  a.*,
  CASE
    WHEN fp.first_pop_time IS NOT NULL
         AND a.report_suite_time >= fp.first_pop_time
         AND a.last_touch_channel_name IN ('Deep Link', 'Direct')
      THEN 'push'
    ELSE a.last_touch_channel_name
  END AS last_touch_channel_name_airship
FROM app_hit_data a
LEFT JOIN first_pop_time_per_visit fp ON a.visits = fp.visits
WHERE
  a.exclude_hit = 0
  AND a.hit_source NOT IN (5, 7, 8, 9)
  AND LEFT(a.report_suite_time, 10) >= '2020-01-01'
