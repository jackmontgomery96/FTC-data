{{ config(materialized='view') }}

WITH monthly_ytd_forecast_2023_data AS (
    SELECT
      DATEADD(year, 1, CAST(date AS DATE)) AS date,
      CAST(total_read_count * 1.1 AS INT) AS total_read
    FROM
      forecast_monthly_ytd_actual_insight_traffic_summary
    WHERE date >= '2022-01-01' AND date <= '2022-12-31'
  ),
  monthly_ytd_forecast_2024_data AS (
    SELECT
      DATEADD(year, 2, CAST(date AS DATE)) AS date,
      CAST(total_read_count * 1.21 AS INT) AS total_read
    FROM
      forecast_monthly_ytd_actual_insight_traffic_summary
    WHERE date >= '2022-01-01' AND date <= '2022-12-31'
  ),
  monthly_ytd_forecast_2025_data AS (
    SELECT
      DATEADD(year, 1, CAST(date AS DATE)) AS date,
      CAST(total_read_count * 1.06 AS INT) AS total_read
    FROM (
      SELECT
        CAST(date AS DATE) AS date,
        total_read_count
      FROM
        forecast_monthly_ytd_actual_insight_traffic_summary
    )
    WHERE YEAR(date) = 2024
  )
SELECT *
FROM monthly_ytd_forecast_2023_data
UNION ALL
SELECT *
FROM monthly_ytd_forecast_2024_data
UNION ALL
SELECT *
FROM monthly_ytd_forecast_2025_data
ORDER BY date ASC
