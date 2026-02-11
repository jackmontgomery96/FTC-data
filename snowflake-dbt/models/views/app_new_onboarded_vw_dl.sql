{{ config(materialized='view') }}

WITH onboarded_users AS (
  SELECT DISTINCT
    LEFT(a.report_suite_time, 10) AS dt,
    visitor_id
  FROM app_hit_data a
  WHERE a.exclude_hit = 0
    AND a.hit_source NOT IN (5, 7, 8, 9)
    AND LEFT(a.report_suite_time, 10) >= '2020-01-01'
    AND LOWER(a.screen_name_evar_text) IN ('whats_new_v3.5_0', 'onboarding')
)
SELECT * FROM onboarded_users
