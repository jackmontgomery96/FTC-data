{{ config(materialized='view') }}

WITH daily_data AS (
    SELECT 
        dt, 
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count
    FROM web_hit_data 
    WHERE dt >= DATEADD('month', -4, CURRENT_DATE) 
      AND dt <= DATEADD('day', -4, CURRENT_DATE) -- Optimization: Limit source data too
    GROUP BY dt
)
SELECT 
    CAST(t1.dt AS DATE) AS TRAFFIC_DATE, 
    t1.page_view_count AS TARGET,
    LAG(t1.page_view_count) OVER (ORDER BY t1.dt) AS prev_day_val,
    t2.page_view_count AS last_month_same_day
FROM daily_data t1
LEFT JOIN daily_data t2 
    ON t2.dt = ADD_MONTHS(t1.dt, -1)
WHERE t1.dt >= DATEADD('month', -3, CURRENT_DATE)
  AND t1.dt <= DATEADD('day', -4, CURRENT_DATE)
