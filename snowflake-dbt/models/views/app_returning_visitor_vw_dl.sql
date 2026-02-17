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
excluded_visitors AS (
    SELECT DISTINCT visitor_id
    FROM app_hit_data
    WHERE LOWER(screen_name_evar_text) LIKE 'onboarding'
),
app_returning_visitor AS (
    SELECT DISTINCT
        SUBSTR(a.report_suite_time, 1, 10) AS dt,
        a.operating_system,
        a.visitor_id
    FROM app_hit_data a
    LEFT JOIN excluded_visitors ev
        ON a.visitor_id = ev.visitor_id
    WHERE a.exclude_hit = 0
      AND a.hit_source NOT IN (5, 7, 8, 9)
      AND SUBSTR(a.report_suite_time, 1, 10) >= '2020-01-01'
      AND ev.visitor_id IS NULL
)
SELECT
    a.dt,
    a.visitor_id,
    b.Operating_system_name
FROM app_returning_visitor a
LEFT JOIN operating_system_mapping b
    ON a.operating_system = b.operating_systems_id
