{{ config(materialized='view') }}

WITH operating_system AS (
    SELECT DISTINCT
      operating_systems_id,
      CASE
        WHEN operating_systems_name LIKE 'iOS%' OR operating_systems_name LIKE 'iPad%' OR LOWER(operating_systems_name) LIKE 'mac%' THEN 'iOS'
        WHEN operating_systems_name LIKE 'Android%' THEN 'Android'
        WHEN operating_systems_name IS NULL OR operating_systems_name = '' THEN 'Others'
        ELSE 'Others'
      END AS operating_system_name
    FROM app_operating_systems
  ), 
  app_returning_visitor AS (
    SELECT DISTINCT visitor_id
    FROM app_hit_data a
    WHERE
      exclude_hit = 0
      AND NOT (hit_source IN (5, 7, 8, 9))
      AND NOT (
        LOWER(a.screen_name_evar_text) LIKE 'whats_new%' OR
        LOWER(a.screen_name_evar_text) LIKE 'onboarding'
      )
      AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
  ), 
  app_returning_opens AS (
    SELECT
      SUBSTR(report_suite_time, 1, 10) AS dt,
      operating_system,
      visits
    FROM app_hit_data a
    WHERE
      exclude_hit = 0
      AND NOT (hit_source IN (5, 7, 8, 9))
      AND NOT (
        LOWER(a.screen_name_evar_text) LIKE 'whats_new%' OR
        LOWER(a.screen_name_evar_text) LIKE 'onboarding'
      )
      AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
      AND visitor_id IN (SELECT visitor_id FROM app_returning_visitor)
  )
SELECT
  a.dt,
  a.visits,
  b.operating_system_name
FROM app_returning_opens a
LEFT JOIN operating_system b ON a.operating_system = b.operating_systems_id
