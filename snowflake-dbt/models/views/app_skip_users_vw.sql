{{ config(materialized='view') }}

WITH operating_system_mapping AS (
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
app_data AS (
    SELECT DISTINCT
        dt,
        operating_system,
        visitor_id
    FROM (
        SELECT
            SUBSTR(report_suite_time, 1, 10) AS dt,
            operating_system,
            visitor_id
        FROM app_hit_data a
        WHERE exclude_hit = 0
          AND hit_source NOT IN (5, 7, 8, 9)
          AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
          AND post_evar40 LIKE 'Onboarding'
          AND screen_name_evar_text LIKE 'home0'
    ) a
)
SELECT
    a.dt,
    a.visitor_id,
    b.Operating_system_name
FROM app_data a
LEFT JOIN operating_system_mapping b
    ON a.operating_system = b.operating_systems_id
