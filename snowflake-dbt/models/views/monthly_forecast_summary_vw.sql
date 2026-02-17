{{ config(materialized='view') }}

WITH
  monthly_forecast_2023_data AS (
   SELECT
     DATEADD(year, 1, CAST(date AS DATE)) AS date, -- Replaced "date_add" with DATEADD
     CAST((total_reader_count * 1.1) AS INT) AS total_reader, -- Removed E0 for Snowflake compatibility
     CAST((total_read_count * 1.1) AS INT) AS total_read -- Removed E0 for Snowflake compatibility
   FROM
     {{ ref('monthly_insight_traffic_read_summary_vw') }} -- Replaced "glue-audience-insights-13867-tdl_wa_prod" with rdl_date_table
   WHERE (date >= CAST('2022-01-01' AS DATE) AND date <= CAST('2022-12-31' AS DATE))
) 
, monthly_forecast_2024_data AS (
   SELECT
     DATEADD(year, 2, CAST(date AS DATE)) AS date, -- Replaced "date_add" with DATEADD
     CAST((total_reader_count * 1.2) AS INT) AS total_reader, -- Removed E0 for Snowflake compatibility
     CAST((total_read_count * 1.2) AS INT) AS total_read -- Removed E0 for Snowflake compatibility
   FROM
     {{ ref('monthly_insight_traffic_read_summary_vw') }} -- Replaced "glue-audience-insights-13867-tdl_wa_prod" with rdl_date_table
   WHERE (date >= CAST('2022-01-01' AS DATE) AND date <= CAST('2022-12-31' AS DATE))
) 
, monthly_forecast_2025_data AS (
   SELECT
     DATEADD(year, 3, CAST(date AS DATE)) AS date, -- Replaced "date_add" with DATEADD
     CAST((total_reader_count * 1.3) AS INT) AS total_reader, -- Removed E0 for Snowflake compatibility
     CAST((total_read_count * 1.3) AS INT) AS total_read -- Removed E0 for Snowflake compatibility
   FROM
     {{ ref('monthly_insight_traffic_read_summary_vw') }} -- Replaced "glue-audience-insights-13867-tdl_wa_prod" with rdl_date_table
   WHERE (date >= CAST('2022-01-01' AS DATE) AND date <= CAST('2022-12-31' AS DATE))
) 
SELECT *
FROM
  monthly_forecast_2023_data
UNION SELECT *
FROM
  monthly_forecast_2024_data
UNION SELECT *
FROM
  monthly_forecast_2025_data
ORDER BY date ASC
