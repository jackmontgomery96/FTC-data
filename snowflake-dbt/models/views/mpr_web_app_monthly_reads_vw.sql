{{ config(materialized='view') }}

WITH web_data AS (
    SELECT 
        'WEB' AS source_name,
        CONCAT(CAST(YEAR(CAST(dt AS DATE)) AS VARCHAR), '-', CAST(MONTH(CAST(dt AS DATE)) AS VARCHAR)) AS year_month,
        sitecore_id,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS web_page_views,
        0 AS app_page_view
    FROM article_practice_summary
    WHERE exclude_hit = 0
        AND dt >= '2023-01-01'
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
        AND (post_evar88_ua_text NOT IN (
            'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp',
            'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
        ) OR post_evar88_ua_text IS NULL)
        AND LOWER(TRIM(site_section_2_name)) <> 'alumni'
    GROUP BY sitecore_id, YEAR(CAST(dt AS DATE)), MONTH(CAST(dt AS DATE))
),
app_data AS (
    SELECT 
        'APP' AS source_name,
        CONCAT(CAST(YEAR(CAST(SUBSTR(report_suite_time, 1, 10) AS DATE)) AS VARCHAR), '-', CAST(MONTH(CAST(SUBSTR(report_suite_time, 1, 10) AS DATE)) AS VARCHAR)) AS year_month,
        REPLACE(REPLACE(sitecore_prop_id, '{'), '}') AS sitecore_id,
        0 AS web_page_views,
        SUM(CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END) AS app_page_views
    FROM app_hit_data
    WHERE exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND SUBSTR(report_suite_time, 1, 10) >= '2023-01-01'
        AND SUBSTR(report_suite_time, 1, 10) IN (
            SELECT DISTINCT date FROM web_load_control_file
        )
    GROUP BY REPLACE(REPLACE(sitecore_prop_id, '{'), '}'), YEAR(CAST(SUBSTR(report_suite_time, 1, 10) AS DATE)), MONTH(CAST(SUBSTR(report_suite_time, 1, 10) AS DATE))
),
union_app_web AS (
    SELECT * FROM web_data
    UNION ALL
    SELECT * FROM app_data
)
SELECT 
    year_month,
    COUNT(DISTINCT sitecore_id) AS sid_count,
    (SUM(web_page_views) + SUM(app_page_view)) AS Pageviews,
    ((SUM(web_page_views) + SUM(app_page_view)) / COUNT(DISTINCT sitecore_id)) AS AVG_Pageviews
FROM union_app_web
GROUP BY year_month;