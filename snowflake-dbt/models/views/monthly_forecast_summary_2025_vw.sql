{{ config(materialized='view') }}

WITH monthly_forecast_2023_data AS (
    SELECT
      DATEADD(year, 1, CAST(date AS DATE)) AS date,
      CAST(total_reader_count * 1.1 AS INT) AS total_reader,
      CAST(total_read_count * 1.1 AS INT) AS total_read
    FROM
      monthly_insight_traffic_read_summary_vw
    WHERE date >= '2022-01-01' AND date <= '2022-12-31'
  ),
  monthly_forecast_2024_data AS (
    SELECT
      DATEADD(year, 2, CAST(date AS DATE)) AS date,
      CAST(total_reader_count * 1.2 AS INT) AS total_reader,
      CAST(total_read_count * 1.2 AS INT) AS total_read
    FROM
      monthly_insight_traffic_read_summary_vw
    WHERE date >= '2022-01-01' AND date <= '2022-12-31'
  ),
  monthly_forecast_2025_data AS (
    SELECT
      DATEADD(year, 1, CAST(date AS DATE)) AS date,
      CAST(total_reader_count * 1.06 AS INT) AS total_reader,
      CAST(total_read_count * 1.06 AS INT) AS total_read
    FROM
      monthly_insight_traffic_read_summary_vw
    WHERE YEAR(date) = 2024
  )
SELECT *
FROM monthly_forecast_2023_data
UNION
SELECT *
FROM monthly_forecast_2024_data
UNION
SELECT *
FROM monthly_forecast_2025_data
ORDER BY date ASC
