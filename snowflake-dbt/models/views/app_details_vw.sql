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
  app_data AS (
    SELECT
      dt,
      last_touch_channel_name,
      screen_name,
      operating_system,
      SUM(page_views) AS page_views
    FROM (
      SELECT
        LEFT(report_suite_time, 10) AS dt,
        last_touch_channel_name_airship AS last_touch_channel_name,
        screen_name_evar_text AS screen_name,
        operating_system,
        CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS page_views
      FROM app_hit_data_parquet_airship_vw a
      WHERE exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LEFT(report_suite_time, 10) >= '2020-01-01'
    ) c
    GROUP BY dt, last_touch_channel_name, screen_name, operating_system
  )
SELECT
  a.dt,
  a.last_touch_channel_name,
  a.screen_name,
  b.Operating_system_name,
  SUM(a.page_views) AS page_views
FROM app_data a
LEFT JOIN operating_system b ON a.operating_system = b.operating_systems_id
GROUP BY a.dt, a.last_touch_channel_name, a.screen_name, b.Operating_system_name
