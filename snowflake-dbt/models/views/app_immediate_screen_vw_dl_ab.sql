{{ config(materialized='view') }}

WITH ordered_events AS (
    SELECT
        SUBSTR(report_suite_time, 1, 10) AS event_date,
        visitor_id,
        CASE WHEN a.ps_prop_id <> 0 THEN 'Registered' ELSE 'Guest' END AS visitor_type,
        operating_system,
        screen_name_evar_text,
        report_suite_time,
        ROW_NUMBER() OVER (
            PARTITION BY visitor_id, SUBSTR(report_suite_time, 1, 10)
            ORDER BY 
                report_suite_time,
                LOWER(COALESCE(screen_name_evar_text, '')),
                LOWER(COALESCE(operating_system, '')),
                LOWER(COALESCE(visitor_id, ''))
        ) AS rn
    FROM app_hit_data a
    WHERE 
        post_page_event = 0
        AND exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
        AND visitor_id IN (SELECT DISTINCT visitor_id FROM app_first_visitor_vw)
),
screen_sequences AS (
    SELECT
        e1.event_date,
        e1.visitor_id,
        e1.visitor_type,
        e1.operating_system,
        e1.screen_name_evar_text AS current_screen,
        e2.screen_name_evar_text AS next_screen
    FROM ordered_events e1
    LEFT JOIN ordered_events e2
        ON e1.visitor_id = e2.visitor_id
        AND e1.event_date = e2.event_date
        AND e1.rn + 1 = e2.rn
),
next_screen_cleaned AS (
    SELECT
        event_date,
        operating_system,
        visitor_type,
        current_screen,
        CASE
            WHEN NULLIF(
                REGEXP_REPLACE(
                    next_screen,
                    '[\p{Z}\p{C}\u00A0\u180E\u200B\u200C\u200D\u2060\uFEFF]+',
                    ''
                ),
                ''
            ) IS NULL THEN NULL
            ELSE next_screen
        END AS next_screen_clean
    FROM screen_sequences
),
after_home_screens AS (
    SELECT
        event_date,
        operating_system,
        visitor_type,
        next_screen_clean AS screen_after_home
    FROM next_screen_cleaned
    WHERE current_screen LIKE 'home0'
      AND next_screen_clean IS NOT NULL
)
SELECT
    event_date,
    operating_system,
    screen_after_home,
    visitor_type,
    COUNT(*) AS page_views_after_home
FROM after_home_screens
GROUP BY event_date, operating_system, screen_after_home, visitor_type
ORDER BY event_date, operating_system, page_views_after_home DESC
