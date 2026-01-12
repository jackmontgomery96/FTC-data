{{ config(materialized='view') }}

WITH
  operating_system AS (
   SELECT DISTINCT
     operating_systems_id,
     (CASE 
        WHEN (operating_systems_name LIKE 'iOS%' OR operating_systems_name LIKE 'iPad%' OR LOWER(operating_systems_name) LIKE 'mac%') THEN 'iOS' 
        WHEN operating_systems_name LIKE 'Android%' THEN 'Android' 
        WHEN (operating_systems_name IS NULL OR operating_systems_name = '' OR operating_systems_name = ' ') THEN 'Others' 
        ELSE 'Others' 
     END) AS Operating_system_name
   FROM
     app_operating_systems
) 
, Completed_registeration_users AS (
   SELECT DISTINCT
     SUBSTR(report_suite_time, 1, 10) AS dt,
     COALESCE(os_map.operating_system_name, 'Others') AS operating_system,
     visitor_id
   FROM
     app_hit_data a
   LEFT JOIN operating_system os_map ON (a.operating_system = os_map.operating_systems_id)
   WHERE (
     exclude_hit = 0 
     AND hit_source NOT IN (5, 7, 8, 9)
     AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01' 
     AND (
       screen_name_evar_text LIKE 'PickYourTopic_Entry' 
       OR screen_name_evar_text LIKE 'PickYourTopic_Social_Entry' 
       OR (
         LOWER(screen_name_evar_text) LIKE 'register' 
         AND LOWER(post_evar40) IN ('whats_new_v3.5_0', 'onboarding') 
         AND register_complete_event_indicator = 1
       )
     )
   )
) 
, Onboarded_users AS (
   SELECT DISTINCT
     SUBSTR(report_suite_time, 1, 10) AS dt,
     visitor_id,
     COALESCE(os_map.operating_system_name, 'Others') AS operating_system
   FROM
     app_hit_data a
   LEFT JOIN operating_system os_map ON (a.operating_system = os_map.operating_systems_id)
   WHERE (
     exclude_hit = 0 
     AND hit_source NOT IN (5, 7, 8, 9)
     AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01' 
     AND LOWER(screen_name_evar_text) IN ('whats_new_v3.5_0', 'onboarding')
   )
) 
SELECT
  COALESCE(s.dt, o.dt) AS dt,
  COALESCE(s.visitor_id, o.visitor_id) AS visitor_id,
  COALESCE(s.operating_system, o.operating_system) AS operating_system,
  (CASE WHEN s.visitor_id IS NOT NULL THEN 1 ELSE 0 END) AS Completed_registeration_users,
  (CASE WHEN o.visitor_id IS NOT NULL THEN 1 ELSE 0 END) AS Onboarded_users
FROM
  Completed_registeration_users s
FULL OUTER JOIN Onboarded_users o ON (s.dt = o.dt AND s.visitor_id = o.visitor_id);