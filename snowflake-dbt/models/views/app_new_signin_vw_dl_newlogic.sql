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
Sign_in_users AS (
    SELECT DISTINCT
        dt,
        operating_system,
        visitor_id
    FROM (
        SELECT DISTINCT
            SUBSTR(report_suite_time, 1, 10) AS dt,
            screen_name_evar_text,
            post_evar40 AS Previous_screen,
            operating_system,
            visitor_id
        FROM app_hit_data a
        WHERE
            exclude_hit = 0
            AND NOT (hit_source IN (5, 7, 8, 9))
            AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
            AND (
                (post_evar40 LIKE 'GetStarted_Entry' AND screen_name_evar_text LIKE 'home0')
                OR (post_evar40 LIKE 'SignIn_Entry' AND screen_name_evar_text LIKE 'home0')
                OR (post_evar40 LIKE 'SignIn_OTP_Entry' AND screen_name_evar_text LIKE 'home0')
                OR (post_evar40 LIKE 'ForgotPassword_Entry' AND screen_name_evar_text LIKE 'home0')
                OR (post_evar40 LIKE 'SocialSignInRequestOTP_Entry' AND screen_name_evar_text LIKE 'home0')
                OR (post_evar40 LIKE 'SignIn_OTP_Social_Entry' AND screen_name_evar_text LIKE 'home0')
            )
    ) a
),
completed_sign_in_users AS (
    SELECT DISTINCT
        SUBSTR(report_suite_time, 1, 10) AS dt,
        operating_system,
        visitor_id
    FROM app_hit_data
    WHERE
        exclude_hit = 0
        AND NOT (hit_source IN (5, 7, 8, 9))
        AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
        AND post_prop55 LIKE 'completed_signin'
        AND (
            (post_evar40 LIKE 'GetStarted_Entry' AND screen_name_evar_text LIKE 'home0')
            OR (post_evar40 LIKE 'SignIn_Entry' AND screen_name_evar_text LIKE 'home0')
            OR (post_evar40 LIKE 'SignIn_OTP_Entry' AND screen_name_evar_text LIKE 'home0')
            OR (post_evar40 LIKE 'ForgotPassword_Entry' AND screen_name_evar_text LIKE 'home0')
            OR (post_evar40 LIKE 'SocialSignInRequestOTP_Entry' AND screen_name_evar_text LIKE 'home0')
            OR (post_evar40 LIKE 'SignIn_OTP_Social_Entry' AND screen_name_evar_text LIKE 'home0')
        )
),
app_data AS (
    SELECT dt, operating_system, visitor_id FROM Sign_in_users
    UNION ALL
    SELECT dt, operating_system, visitor_id FROM completed_sign_in_users
),
Sign_in_app_users AS (
    SELECT
        dt,
        visitor_id,
        COALESCE(os_map.operating_system_name, 'Others') AS operating_system
    FROM app_data a
    LEFT JOIN operating_system os_map ON a.operating_system = os_map.operating_systems_id
),
Onboarded_users AS (
    SELECT DISTINCT
        SUBSTR(report_suite_time, 1, 10) AS dt,
        visitor_id,
        COALESCE(os_map.operating_system_name, 'Others') AS operating_system
    FROM app_hit_data a
    LEFT JOIN operating_system os_map ON a.operating_system = os_map.operating_systems_id
    WHERE
        exclude_hit = 0
        AND NOT (hit_source IN (5, 7, 8, 9))
        AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
        AND LOWER(screen_name_evar_text) IN ('whats_new_v3.5_0', 'onboarding')
)
SELECT
    COALESCE(s.dt, o.dt) AS dt,
    COALESCE(s.visitor_id, o.visitor_id) AS visitor_id,
    COALESCE(s.operating_system, o.operating_system) AS operating_system,
    CASE WHEN s.visitor_id IS NOT NULL THEN 1 ELSE 0 END AS Sign_in_users,
    CASE WHEN o.visitor_id IS NOT NULL THEN 1 ELSE 0 END AS Onboarded_users
FROM Sign_in_app_users s
FULL OUTER JOIN Onboarded_users o ON s.dt = o.dt AND s.visitor_id = o.visitor_id
