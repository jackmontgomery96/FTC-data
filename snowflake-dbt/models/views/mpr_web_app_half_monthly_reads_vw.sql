{{ config(materialized='view') }}

WITH web_data AS (
    SELECT 
        'WEB' AS source_name,
        CONCAT(CAST(YEAR(CAST(dt AS DATE)) AS VARCHAR), '-', CAST(MONTH(CAST(dt AS DATE)) AS VARCHAR)) AS year_month,
        CASE WHEN DAY(CAST(dt AS DATE)) <= 15 THEN '1' ELSE '2' END AS half_month_number,
        sitecore_id,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS web_page_views,
        0 AS app_page_views
    FROM article_practice_summary
    WHERE exclude_hit = 0
        AND dt >= '2023-01-01'
        AND NOT (hit_source IN (5, 7, 8, 9))
        AND user_server IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
        AND (post_evar88_ua_text IS NULL OR NOT (post_evar88_ua_text IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)')))
        AND LOWER(TRIM(site_section_2_name)) <> 'alumni'
        AND article_flag_indicator = 'Y'
    GROUP BY sitecore_id, YEAR(CAST(dt AS DATE)), MONTH(CAST(dt AS DATE)), CASE WHEN DAY(CAST(dt AS DATE)) <= 15 THEN '1' ELSE '2' END
),
app_data AS (
    SELECT 
        'APP' AS source_name,
        CONCAT(CAST(YEAR(CAST(SUBSTR(report_suite_time, 1, 10) AS DATE)) AS VARCHAR), '-', CAST(MONTH(CAST(SUBSTR(report_suite_time, 1, 10) AS DATE)) AS VARCHAR)) AS year_month,
        CASE WHEN DAY(CAST(SUBSTR(report_suite_time, 1, 10) AS DATE)) <= 15 THEN '1' ELSE '2' END AS half_month_number,
        REPLACE(REPLACE(sitecore_prop_id, '{', ''), '}', '') AS sitecore_id,
        0 AS web_page_views,
        SUM(CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END) AS app_page_views
    FROM app_hit_data
    WHERE exclude_hit = 0
        AND NOT (hit_source IN (5, 7, 8, 9))
        AND SUBSTR(report_suite_time, 1, 10) >= '2023-01-01'
        AND SUBSTR(report_suite_time, 1, 10) IN (SELECT DISTINCT date FROM web_load_control_file)
    GROUP BY REPLACE(REPLACE(sitecore_prop_id, '{', ''), '}', ''), YEAR(CAST(SUBSTR(report_suite_time, 1, 10) AS DATE)), MONTH(CAST(SUBSTR(report_suite_time, 1, 10) AS DATE)), CASE WHEN DAY(CAST(SUBSTR(report_suite_time, 1, 10) AS DATE)) <= 15 THEN '1' ELSE '2' END
),
union_web_app AS (
    SELECT * FROM web_data
    UNION ALL
    SELECT * FROM app_data
)
SELECT 
    year_month,
    half_month_number,
    COUNT(DISTINCT sitecore_id) AS sid_count,
    SUM(web_page_views) + SUM(app_page_views) AS Pageviews,
    (SUM(web_page_views) + SUM(app_page_views)) / COUNT(DISTINCT sitecore_id) AS AVG_Pageviews
FROM union_web_app
GROUP BY year_month, half_month_number
