{{ config(materialized='view') }}

SELECT
  o.dt,
  COUNT(DISTINCT o.visitor_id) AS total_visitors,
    COUNT(DISTINCT f.visitor_id) AS first_time_visitors,
    (COUNT(DISTINCT o.visitor_id) - COUNT(DISTINCT f.visitor_id)) AS returning_visitors
FROM {{ ref('app_overall_metrics_vw_dl') }} o
LEFT JOIN {{ ref('app_first_visitor_vw') }} f
    ON o.visitor_id = f.visitor_id
GROUP BY o.dt
