{{ config(materialized='view') }}

SELECT
  CAST(TO_TIMESTAMP(create_at_date, 'YYYY-MM-DD"T"HH24:MI:SS.FF3"Z"') AS DATE) AS dt,
  auditee_identifier
FROM
  user_event_audit
WHERE Event_text = 'Registered' 
  AND Client_Identifier IN ('Insights') 
  AND TO_TIMESTAMP(create_at_date, 'YYYY-MM-DD"T"HH24:MI:SS.FF3"Z"') >= TIMESTAMP '2021-01-01 00:00:00' 
  AND TO_TIMESTAMP(create_at_date, 'YYYY-MM-DD"T"HH24:MI:SS.FF3"Z"') <= TIMESTAMP '2025-06-30 00:00:00';