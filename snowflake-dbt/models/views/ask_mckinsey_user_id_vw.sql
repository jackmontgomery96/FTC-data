{{ config(materialized='view') }}

SELECT *
FROM {{ ref('askinsights_chat_history') }}
