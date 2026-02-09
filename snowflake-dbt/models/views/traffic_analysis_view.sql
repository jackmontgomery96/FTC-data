{{ config(materialized='view') }}

WITH current_data AS (
    SELECT 
    dt, 
    sum(CASE WHEN (post_page_event = 0) THEN 1 ELSE 0 END) page_view_count
    FROM web_hit_data 
    WHERE dt = CURRENT_DATE - 1
    group by dt
),
last_month_same_day AS (
    -- ADD_MONTHS handles edge cases (e.g. Mar 30 -> Feb 28) automatically
    SELECT 
    sum(CASE WHEN (post_page_event = 0) THEN 1 ELSE 0 END) page_view_prev_month_val
    FROM web_hit_data
    WHERE dt = ADD_MONTHS(CURRENT_DATE, -1)
),
current_month_stats AS (
    SELECT 
    AVG(page_views) AS curr_month_avg
FROM (
    SELECT
        dt,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_views
    FROM 
        web_hit_data
    WHERE 
        dt >= DATE_TRUNC('MONTH', CURRENT_DATE - 1)
        AND dt < CURRENT_DATE - 1
    GROUP BY
        dt
)
)
SELECT 
    c.dt,
    c.page_view_count,
    l.page_view_prev_month_val,
    m.curr_month_avg
FROM current_data c
CROSS JOIN last_month_same_day l
CROSS JOIN current_month_stats m
