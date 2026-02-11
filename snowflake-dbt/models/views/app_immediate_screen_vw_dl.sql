{{ config(materialized='view') }}

WITH operating_system AS (
    SELECT DISTINCT
      operating_systems_id,
      CASE
        WHEN operating_systems_name LIKE 'iOS%' OR operating_systems_name LIKE 'iPad%' OR LOWER(operating_systems_name) LIKE 'mac%' THEN 'iOS'
        WHEN operating_systems_name LIKE 'Android%' THEN 'Android'
        WHEN operating_systems_name IS NULL OR operating_systems_name = '' OR operating_systems_name = ' ' THEN 'Others'
        ELSE 'Others'
      END AS Operating_system_name
    FROM app_operating_systems
  ),
  first_visit AS (
    SELECT
      MIN(DATE(LEFT(report_suite_time, 10))) AS report_date,
      visitor_id
    FROM app_hit_data
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
    GROUP BY visitor_id
  ),
  app_data_all_users AS (
    SELECT
      dt,
      visitor_id,
      screen_name_evar_text,
      operating_system,
      SUM(page_views) AS page_views
    FROM (
      SELECT DISTINCT
        LEFT(report_suite_time, 10) AS dt,
        visitor_id,
        screen_name_evar_text,
        operating_system,
        ROW_NUMBER() OVER (PARTITION BY visitor_id ORDER BY report_suite_time ASC) AS rn,
        CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS page_views
      FROM app_hit_data
      WHERE exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LEFT(report_suite_time, 10) >= '2020-01-01'
        AND visitor_id IN (SELECT visitor_id FROM first_visit)
        AND post_evar40 LIKE 'home0'
        AND screen_name_evar_text <> ''
    ) a
    WHERE a.rn = 1
    GROUP BY dt, visitor_id, screen_name_evar_text, operating_system
  ),
  app_data_registered_users AS (
    SELECT
      dt,
      visitor_id,
      screen_name_evar_text,
      operating_system,
      SUM(registered_views) AS registered_views
    FROM (
      SELECT DISTINCT
        LEFT(report_suite_time, 10) AS dt,
        visitor_id,
        screen_name_evar_text,
        operating_system,
        ROW_NUMBER() OVER (PARTITION BY visitor_id ORDER BY report_suite_time ASC) AS rn,
        CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS registered_views
      FROM app_hit_data
      WHERE exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LEFT(report_suite_time, 10) >= '2020-01-01'
        AND visitor_id IN (SELECT visitor_id FROM first_visit)
        AND post_evar40 LIKE 'home0'
        AND screen_name_evar_text <> ''
        AND ps_prop_id <> 0
    ) a
    WHERE a.rn = 1
    GROUP BY dt, visitor_id, screen_name_evar_text, operating_system
  ),
  app_data AS (
    SELECT
      a.dt,
      a.visitor_id,
      a.screen_name_evar_text,
      a.operating_system,
      SUM(a.page_views) AS page_views,
      SUM(b.registered_views) AS registered_views
    FROM app_data_all_users a
    LEFT JOIN app_data_registered_users b
      ON a.dt = b.dt
      AND a.visitor_id = b.visitor_id
      AND a.operating_system = b.operating_system
      AND a.screen_name_evar_text = b.screen_name_evar_text
    GROUP BY a.dt, a.visitor_id, a.screen_name_evar_text, a.operating_system
  )
SELECT
  a.dt,
  a.screen_name_evar_text AS screen_name,
  b.Operating_system_name,
  SUM(a.page_views) AS page_views,
  SUM(a.registered_views) AS registered_views
FROM app_data a
LEFT JOIN operating_system b ON a.operating_system = b.operating_systems_id
GROUP BY a.dt, a.screen_name_evar_text, b.Operating_system_name
