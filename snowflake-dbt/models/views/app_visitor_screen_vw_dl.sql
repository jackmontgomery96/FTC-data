{{ config(materialized='view') }}

WITH
  operating_system AS (
   SELECT DISTINCT
     operating_systems_id,
     (CASE WHEN ((operating_systems_name LIKE 'iOS%') OR (operating_systems_name LIKE 'iPad%') OR (LOWER(operating_systems_name) LIKE 'mac%')) THEN 'iOS' WHEN (operating_systems_name LIKE 'Android%') THEN 'Android' WHEN ((operating_systems_name IS NULL) OR (operating_systems_name = '')) THEN 'Others' ELSE 'Others' END) AS Operating_system_name
   FROM
     app_operating_systems
) 
, visitor_data AS (
   SELECT
     visitor_id,
     (CASE WHEN (a.ps_prop_id <> 0) THEN 'Registered' ELSE 'Guest' END) AS Visitor_type,
     dt,
     operating_system,
     screen_name_evar_text,
     post_page_event
   FROM
     app_hit_data a
   WHERE ((exclude_hit = 0) AND (NOT (hit_source IN (5, 7, 8, 9))) AND (SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'))
) 
SELECT
  a.dt,
  b.Operating_system_name,
  visitor_id AS visitor,
  Visitor_type,
  (CASE WHEN (post_page_event = 0) THEN 1 ELSE 0 END) AS page_views,
  screen_name_evar_text AS screen_name
FROM
  visitor_data a
LEFT JOIN operating_system b ON (a.operating_system = b.operating_systems_id);