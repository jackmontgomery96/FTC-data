{{ config(materialized='view') }}

SELECT *
FROM
  ring_central_events_data re
LEFT JOIN ring_central_events_registrations_data rr ON (re.id = rr.eventid)
