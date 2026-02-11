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
all_users AS (
    SELECT
        SUBSTR(report_suite_time, 1, 10) AS dt,
        operating_system,
        screen_name_evar_text AS screen_name,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_views
    FROM app_hit_data_parquet_airship_vw
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
      AND LOWER(last_touch_channel_name_airship) = 'push'
    GROUP BY
        SUBSTR(report_suite_time, 1, 10),
        operating_system,
        screen_name_evar_text
),
registered_psid_exists AS (
    SELECT
        SUBSTR(report_suite_time, 1, 10) AS dt,
        operating_system,
        screen_name_evar_text AS screen_name,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS registered_views
    FROM app_hit_data_parquet_airship_vw
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
      AND ps_prop_id <> 0
      AND LOWER(last_touch_channel_name_airship) = 'push'
    GROUP BY
        SUBSTR(report_suite_time, 1, 10),
        operating_system,
        screen_name_evar_text
),
app_data AS (
    SELECT
        a.dt,
        a.operating_system,
        a.screen_name,
        a.page_views,
        COALESCE(b.registered_views, 0) AS registered_views
    FROM all_users a
    LEFT JOIN registered_psid_exists b
        ON a.dt = b.dt
        AND a.screen_name = b.screen_name
        AND a.operating_system = b.operating_system
)
SELECT
    a.dt,
    b.Operating_system_name,
    a.screen_name,
    SUM(a.page_views) AS page_views,
    SUM(a.registered_views) AS registered_views
FROM app_data a
LEFT JOIN operating_system b
    ON a.operating_system = b.operating_systems_id
GROUP BY
    a.dt,
    b.Operating_system_name,
    a.screen_name
