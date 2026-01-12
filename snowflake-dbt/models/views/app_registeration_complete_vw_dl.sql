{{ config(materialized='view') }}

WITH operating_system AS (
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
        END AS Operating_system_name
    FROM app_operating_systems
),
Completed_registeration_users AS (
    SELECT DISTINCT
        SUBSTR(report_suite_time, 1, 10) AS dt,
        operating_system,
        visitor_id
    FROM app_hit_data a
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
      AND (
          post_prop55 LIKE 'completed_registration'
          OR (LOWER(screen_name_evar_text) LIKE 'pickyourtopic' AND LOWER(post_evar40) LIKE 'register')
          OR (LOWER(screen_name_evar_text) LIKE 'pickyourtopic_entry' AND LOWER(post_evar40) LIKE 'register_entry')
          OR register_complete_event_indicator = 1
      )
)
SELECT
    a.dt,
    a.visitor_id,
    CASE
        WHEN b.Operating_system_name = 'iOS' THEN 'iOS'
        WHEN b.Operating_system_name = 'Android' THEN 'Android'
        WHEN b.Operating_system_name = 'Others' THEN 'Others'
        WHEN b.Operating_system_name IS NULL OR b.Operating_system_name = '' THEN 'Others'
    END AS Operating_system_name
FROM Completed_registeration_users a
LEFT JOIN operating_system b
    ON a.operating_system = b.operating_systems_id;