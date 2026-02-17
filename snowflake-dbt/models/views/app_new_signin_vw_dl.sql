{{ config(materialized='view') }}

WITH sign_in_attempt_users AS (
    SELECT DISTINCT
      LEFT(report_suite_time, 10) AS dt,
      operating_system,
      visitor_id
    FROM app_hit_data a
    WHERE a.exclude_hit = 0
      AND a.hit_source NOT IN (5, 7, 8, 9)
      AND LEFT(a.report_suite_time, 10) >= '2020-01-01'
      AND (
        (a.post_evar40 LIKE 'GetStarted_Entry' AND a.screen_name_evar_text LIKE 'home0')
        OR (a.post_evar40 LIKE 'SignIn_Entry' AND a.screen_name_evar_text LIKE 'home0')
        OR (a.post_evar40 LIKE 'SignIn_OTP_Entry' AND a.screen_name_evar_text LIKE 'home0')
        OR (a.post_evar40 LIKE 'ForgotPassword_Entry' AND a.screen_name_evar_text LIKE 'home0')
        OR (a.post_evar40 LIKE 'SocialSignInRequestOTP_Entry' AND a.screen_name_evar_text LIKE 'home0')
        OR (a.post_evar40 LIKE 'SignIn_OTP_Social_Entry' AND a.screen_name_evar_text LIKE 'home0')
      )
  ),
  completed_sign_in_users AS (
    SELECT DISTINCT
      LEFT(report_suite_time, 10) AS dt,
      operating_system,
      visitor_id
    FROM app_hit_data
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND LEFT(report_suite_time, 10) >= '2020-01-01'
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
    SELECT
      dt,
      operating_system,
      visitor_id
    FROM sign_in_attempt_users
    UNION ALL
    SELECT
      dt,
      operating_system,
      visitor_id
    FROM completed_sign_in_users
  ),
  operating_system AS (
    SELECT DISTINCT
      operating_systems_id,
      CASE
        WHEN operating_systems_name LIKE 'iOS%' OR operating_systems_name LIKE 'iPad%' OR LOWER(operating_systems_name) LIKE 'mac%' THEN 'iOS'
        WHEN operating_systems_name LIKE 'Android%' THEN 'Android'
        WHEN operating_systems_name IS NULL OR operating_systems_name = '' THEN 'Others'
        ELSE 'Others'
      END AS Operating_system_name
    FROM app_operating_systems
  )
SELECT
  a.dt,
  a.visitor_id,
  b.Operating_system_name
FROM app_data a
LEFT JOIN operating_system b ON a.operating_system = b.operating_systems_id
