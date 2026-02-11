{{ config(materialized='view') }}

WITH operating_system AS (
    SELECT DISTINCT
      operating_systems_id,
      CASE
        WHEN operating_systems_name LIKE 'iOS%' OR operating_systems_name LIKE 'iPad%' OR LOWER(operating_systems_name) LIKE 'mac%' THEN 'iOS'
        WHEN operating_systems_name LIKE 'Android%' THEN 'Android'
        WHEN operating_systems_name IS NULL OR operating_systems_name = '' THEN 'Others'
        ELSE 'Others'
      END AS Operating_system_name
    FROM app_operating_systems
  ),
  app_first_opens AS (
    SELECT DISTINCT
      LEFT(report_suite_time, 10) AS dt,
      operating_system,
      visits
    FROM app_hit_data a
    WHERE a.exclude_hit = 0
      AND a.hit_source NOT IN (5, 7, 8, 9)
      AND LOWER(a.screen_name_evar_text) IN ('whats_new_v3.5_0', 'onboarding')
      AND LEFT(report_suite_time, 10) >= '2020-01-01'
  )
SELECT
  dt,
  visits,
  CASE
    WHEN Operating_system_name = 'iOS' THEN 'iOS'
    WHEN Operating_system_name = 'Android' THEN 'Android'
    WHEN Operating_system_name = 'Others' THEN 'Others'
    WHEN Operating_system_name IS NULL OR Operating_system_name = '' THEN 'Others'
  END AS Operating_system_name
FROM (
  SELECT
    a.dt,
    a.visits,
    b.Operating_system_name
  FROM app_first_opens a
  LEFT JOIN operating_system b ON a.operating_system = b.operating_systems_id
) c
