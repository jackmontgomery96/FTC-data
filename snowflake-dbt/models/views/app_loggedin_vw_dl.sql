{{ config(materialized='view') }}

WITH operating_system AS (
    SELECT DISTINCT
      operating_systems_id,
      CASE
        WHEN operating_systems_name LIKE 'iOS%'
          OR operating_systems_name LIKE 'iPad%'
          OR LOWER(operating_systems_name) LIKE 'mac%'
          THEN 'iOS'
        WHEN operating_systems_name LIKE 'Android%' THEN 'Android'
        WHEN operating_systems_name IS NULL OR operating_systems_name = '' THEN 'Others'
        ELSE 'Others'
      END AS operating_system_name
    FROM app_operating_systems
  ),
  app_data AS (
    SELECT DISTINCT
      LEFT(report_suite_time, 10) AS dt,
      visitor_id,
      operating_system
    FROM app_hit_data
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND LEFT(report_suite_time, 10) >= '2020-01-01'
      AND LEFT(report_suite_time, 10) <= '2025-06-30'
      AND ps_prop_id <> 0
  )
SELECT
  a.dt,
  a.visitor_id,
  a.operating_system,
  b.operating_systems_id,
  b.operating_system_name
FROM app_data a
LEFT JOIN operating_system b ON a.operating_system = b.operating_systems_id
