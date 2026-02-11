{{ config(materialized='view') }}

WITH distinct_messages AS (
    SELECT DISTINCT
      message,
      occurred_date
    FROM airship_rtds_data_vw
    WHERE detailed_event_type = 'SEND'
  )
SELECT
  av.occurred_date AS delivery_date,
  av.message,
  av.device_type AS OS,
  COUNT(CASE WHEN av.detailed_event_type = 'SEND' AND alerting = 'true' THEN 1 END) AS total_delivery,
  COUNT(CASE WHEN av.detailed_event_type = 'DIRECT_OPEN' THEN 1 END) AS direct_opens,
  COUNT(CASE WHEN av.detailed_event_type = 'INDIRECT_OPEN_BASE' THEN 1 END) AS indirect_opens,
  COUNT(CASE WHEN av.detailed_event_type = 'DIRECT_OPEN' THEN 1 END)
    + COUNT(CASE WHEN av.detailed_event_type = 'INDIRECT_OPEN_BASE' THEN 1 END) AS total_opens,
  CASE
    WHEN COUNT(CASE WHEN av.detailed_event_type = 'SEND' AND alerting = 'true' THEN 1 END) = 0 THEN 0
    ELSE ROUND(
      (COUNT(CASE WHEN av.detailed_event_type = 'DIRECT_OPEN' THEN 1 END) * 1E2)
      / COUNT(CASE WHEN av.detailed_event_type = 'SEND' AND alerting = 'true' THEN 1 END)
    , 2)
  END AS direct_open_rate,
  CASE
    WHEN COUNT(CASE WHEN av.detailed_event_type = 'SEND' AND alerting = 'true' THEN 1 END) = 0 THEN 0
    ELSE ROUND(
      (COUNT(CASE WHEN av.detailed_event_type = 'INDIRECT_OPEN_BASE' THEN 1 END) * 1E2)
      / COUNT(CASE WHEN av.detailed_event_type = 'SEND' AND alerting = 'true' THEN 1 END)
    , 2)
  END AS indirect_open_rate
FROM airship_rtds_data_vw av
INNER JOIN all_send_messages sm
  ON av.message = sm.message AND av.occurred_date = sm.occurred_date
WHERE av.detailed_event_type IN ('SEND', 'INDIRECT_OPEN_BASE', 'DIRECT_OPEN')
GROUP BY av.occurred_date, av.message, av.device_type
