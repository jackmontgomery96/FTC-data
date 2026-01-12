{{ config(materialized='view') }}

WITH operating_systems_map AS (
    SELECT DISTINCT
        operating_systems_id,
        CASE
            WHEN operating_systems_name LIKE 'iOS%'
              OR operating_systems_name LIKE 'iPad%'
              OR LOWER(operating_systems_name) LIKE 'mac%' THEN 'iOS'
            WHEN operating_systems_name LIKE 'Android%' THEN 'Android'
            WHEN operating_systems_name IS NULL
              OR operating_systems_name = ''
              OR operating_systems_name = ' ' THEN 'Others'
            ELSE 'Others'
        END AS operating_system_name
    FROM app_operating_systems
), 
completed_registration_users AS (
    SELECT DISTINCT
        SUBSTR(a.report_suite_time, 1, 10) AS date,
        a.visitor_id,
        COALESCE(os_map.operating_system_name, 'Others') AS operating_system
    FROM app_hit_data a
    LEFT JOIN operating_systems_map os_map
        ON a.operating_system = os_map.operating_systems_id
    WHERE a.exclude_hit = 0
      AND a.hit_source NOT IN (5, 7, 8, 9)
      AND SUBSTR(a.report_suite_time, 1, 10) >= '2020-01-01'
      AND (
          post_prop55 LIKE 'completed_registration'
          OR (LOWER(screen_name_evar_text) = 'pickyourtopic' AND LOWER(post_evar40) = 'register')
          OR (LOWER(screen_name_evar_text) = 'pickyourtopic_entry' AND LOWER(post_evar40) = 'register_entry')
          OR register_complete_event_indicator = 1
      )
), 
started_registration_users AS (
    SELECT DISTINCT
        SUBSTR(a.report_suite_time, 1, 10) AS date,
        a.visitor_id,
        COALESCE(os_map.operating_system_name, 'Others') AS operating_system
    FROM app_hit_data a
    LEFT JOIN operating_systems_map os_map
        ON a.operating_system = os_map.operating_systems_id
    WHERE a.exclude_hit = 0
      AND a.hit_source NOT IN (5, 7, 8, 9)
      AND SUBSTR(a.report_suite_time, 1, 10) >= '2020-01-01'
      AND (
          post_prop55 LIKE 'started_registration'
          OR (LOWER(screen_name_evar_text) = 'register_entry' AND LOWER(post_evar40) = 'getstarted')
          OR (LOWER(screen_name_evar_text) = 'register' AND LOWER(post_evar40) = 'getstarted')
          OR register_start_event_indicator = 1
      )
)
SELECT
    COALESCE(s.date, c.date) AS date,
    COALESCE(s.visitor_id, c.visitor_id) AS visitor_id,
    COALESCE(s.operating_system, c.operating_system) AS operating_system,
    CASE WHEN s.visitor_id IS NOT NULL THEN 1 ELSE 0 END AS reg_start_count,
    CASE WHEN c.visitor_id IS NOT NULL THEN 1 ELSE 0 END AS reg_complete_count
FROM started_registration_users s
FULL JOIN completed_registration_users c
    ON s.date = c.date AND s.visitor_id = c.visitor_id;