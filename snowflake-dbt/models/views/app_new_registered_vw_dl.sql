{{ config(materialized='view') }}

WITH
  new_registered_visitors AS (
   SELECT DISTINCT
     AUDITEE_IDENTIFIER AS user_id
   , CAST(TO_TIMESTAMP(CREATE_AT_DATE, 'YYYY-MM-DD"T"HH24:MI:SS.FF3"Z"') AS DATE) AS dt
   FROM
     USER_EVENT_AUDIT
   WHERE ((CLIENT_IDENTIFIER IN ('Insights')) AND (TO_TIMESTAMP(CREATE_AT_DATE, 'YYYY-MM-DD"T"HH24:MI:SS.FF3"Z"') >= TIMESTAMP '2020-01-01 00:00:00') AND (EVENT_TEXT = 'Registered'))
) 
, app_os_users AS (
   SELECT DISTINCT
     OPERATING_SYSTEM
   , VISITOR_ID
   , PS_PROP_ID
   FROM
     APP_HIT_DATA
) 
, app_data AS (
   SELECT
     b.dt
   , a.OPERATING_SYSTEM
   , a.VISITOR_ID
   FROM
     (app_os_users a
   INNER JOIN new_registered_visitors b ON (b.user_id = a.PS_PROP_ID))
) 
, operating_system AS (
   SELECT DISTINCT
     OPERATING_SYSTEMS_ID
   , (CASE WHEN ((OPERATING_SYSTEMS_NAME LIKE 'iOS%') OR (OPERATING_SYSTEMS_NAME LIKE 'iPad%') OR (LOWER(OPERATING_SYSTEMS_NAME) LIKE 'mac%')) THEN 'iOS' WHEN (OPERATING_SYSTEMS_NAME LIKE 'Android%') THEN 'Android' WHEN ((OPERATING_SYSTEMS_NAME IS NULL) OR (OPERATING_SYSTEMS_NAME = '')) THEN 'Others' ELSE 'Others' END) AS Operating_system_name
   FROM
     APP_OPERATING_SYSTEMS
) 
SELECT
  a.dt
, a.VISITOR_ID
, b.Operating_system_name
FROM
  (app_data a
LEFT JOIN operating_system b ON (a.OPERATING_SYSTEM = b.OPERATING_SYSTEMS_ID))
