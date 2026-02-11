{{ config(materialized='view') }}

WITH new_registered_visitors AS (
    SELECT DISTINCT
      a.audit_identifier AS ID,
      a.auditor_identifier,
      a.auditee_identifier,
      a.request_identifier,
      a.client_identifier,
      a.event_text,
      TO_DATE(TO_TIMESTAMP(a.create_at_date, 'YYYY-MM-DD"T"HH24:MI:SS.FF3"Z"')) AS dt,
      b.user_identifier,
      b.metadata_text
    FROM user_event_audit a
    INNER JOIN user_subscription b ON a.auditor_identifier = b.user_identifier
    WHERE a.Client_Identifier IN ('Insights')
      AND TO_TIMESTAMP(a.create_at_date, 'YYYY-MM-DD"T"HH24:MI:SS.FF3"Z"') >= '2020-01-01 00:00:00'
      AND a.Event_text = 'Registered'
      AND b.metadata_text LIKE '%S004%'
  ),
  app_os_users AS (
    SELECT DISTINCT
      operating_system,
      ps_prop_id
    FROM app_hit_data
  ),
  app_data AS (
    SELECT
      dt,
      a.operating_system,
      b.auditor_identifier AS id
    FROM app_os_users a
    RIGHT JOIN new_registered_visitors b ON a.ps_prop_id = b.auditor_identifier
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
  a.id,
  b.Operating_system_name
FROM app_data a
LEFT JOIN operating_system b ON a.operating_system = b.operating_systems_id
