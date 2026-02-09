{{ config(materialized='view') }}

SELECT *
FROM monthly_insight_traffic_read_summary
