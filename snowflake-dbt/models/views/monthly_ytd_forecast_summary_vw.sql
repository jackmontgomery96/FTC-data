{{ config(materialized='view') }}

WITH
  monthly_ytd_forecast_2023_data AS (
   SELECT
     DATEADD(year, 1, CAST(date AS DATE)) AS date,  -- Replaced "date_add" with DATEADD
     CAST((total_read_count * 1.1E0) AS INT) AS total_read
   FROM
     forecast_monthly_ytd_actual_insight_traffic_summary  -- Removed "glue-audience-insights-13867-tdl_wa_prod"
   WHERE (date >= '2022-01-01' AND date <= '2022-12-31')
) 
, monthly_ytd_forecast_2024_data AS (
   SELECT
     DATEADD(year, 2, CAST(date AS DATE)) AS date,  -- Replaced "date_add" with DATEADD
     CAST((total_read_count * 1.21E0) AS INT) AS total_read
   FROM
     forecast_monthly_ytd_actual_insight_traffic_summary  -- Removed "glue-audience-insights-13867-tdl_wa_prod"
   WHERE (date >= '2022-01-01' AND date <= '2022-12-31')
) 
, monthly_ytd_forecast_2025_data AS (
   SELECT
     DATEADD(year, 1, CAST(date AS DATE)) AS date,  -- Replaced "date_add" with DATEADD
     CAST((total_read_count * 1.1E0) AS INT) AS total_read
   FROM
     (
      SELECT
        CAST(date AS DATE) AS date,
        total_read_count
      FROM
        forecast_monthly_ytd_actual_insight_traffic_summary  -- Removed "glue-audience-insights-13867-tdl_wa_prod"
      UNION
      SELECT
        CAST(date AS DATE) AS date,
        total_read_count
      FROM
        forecast_fifteen_day_monthly_ytd_actual_insight_traffic_summary  -- Removed "glue-audience-insights-13867-tdl_wa_prod"
      WHERE (YEAR(CAST(date AS DATE)) = YEAR(CURRENT_DATE()) AND MONTH(CAST(date AS DATE)) = MONTH(CURRENT_DATE()))
   ) 
   WHERE YEAR(CAST(date AS DATE)) = 2024
) 
SELECT *
FROM
  monthly_ytd_forecast_2023_data
UNION ALL
SELECT *
FROM
  monthly_ytd_forecast_2024_data
ORDER BY date ASC;