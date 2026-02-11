{{ config(materialized='view') }}

SELECT
  dt,
  Screen_type,
  SUM(Total_pageTime) AS Total_pageTime,
  SUM(Registered_pageTime) AS Registered_pageTime,
  (SUM(Total_pageTime) / COUNT(DISTINCT visitor_id)) AS average_pageTime
FROM app_timespent_vw_dl
GROUP BY dt, Screen_type
