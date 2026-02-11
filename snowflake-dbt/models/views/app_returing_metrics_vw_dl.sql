{{ config(materialized='view') }}

WITH operating_system AS (
    SELECT DISTINCT
        operating_systems_id,
        CASE
            WHEN operating_systems_name LIKE 'iOS%'
                OR operating_systems_name LIKE 'iPad%'
                OR LOWER(operating_systems_name) LIKE 'mac%' THEN 'iOS'
            WHEN operating_systems_name LIKE 'Android%' THEN 'Android'
            WHEN operating_systems_name IS NULL OR operating_systems_name = '' THEN 'Others'
            ELSE 'Others'
        END AS Operating_system_name
    FROM app_operating_systems
),
overall_data AS (
    SELECT DISTINCT
        SUBSTR(report_suite_time, 1, 10) AS dt,
        operating_system,
        visitor_id,
        visits
    FROM app_hit_data a
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
),
app_first_opens AS (
    SELECT DISTINCT
        SUBSTR(report_suite_time, 1, 10) AS dt,
        operating_system,
        visitor_id
    FROM app_hit_data a
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND (LOWER(a.screen_name_evar_text) LIKE 'whats_new%' OR LOWER(a.screen_name_evar_text) LIKE 'onboarding')
      AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
)
SELECT
    o.dt,
    o.visitor_id,
    o.visits,
    os.Operating_system_name
FROM overall_data o
LEFT JOIN app_first_opens f ON o.visitor_id = f.visitor_id
LEFT JOIN operating_system os ON o.operating_system = os.operating_systems_id
WHERE f.visitor_id IS NULL
