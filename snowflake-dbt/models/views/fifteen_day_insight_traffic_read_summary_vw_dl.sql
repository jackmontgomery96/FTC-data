{{ config(materialized='view') }}

SELECT * FROM FIFTEEN_DAY_INSIGHT_TRAFFIC_READ_SUMMARY;