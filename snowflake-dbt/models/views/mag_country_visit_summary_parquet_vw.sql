{{ config(materialized='view') }}

SELECT * FROM (
    SELECT 
        'web' as source,
        EXTRACT(YEAR FROM TRY_TO_DATE(traffic_date)) as year_y,
        EXTRACT(MONTH FROM TRY_TO_DATE(traffic_date)) as month_m,
        country_name,
        SUM(page_view) as page_views,
        COUNT(DISTINCT visits) as visit_count,
        COUNT(DISTINCT visitor_id) as unique_visitor_count
    FROM monthly_dotcom_summary_parquet a
    WHERE (
        (LOWER(TRIM(site_section_2_evar_name)) <> 'alumni') 
        AND (LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org'))
        AND (article_flag_indicator = 'Y')
        AND ((country_name <> '') OR (country_name IS NOT NULL))
        AND ((post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)')) OR (post_evar88_ua_text IS NULL))
        AND (TRY_TO_DATE(traffic_date) >= DATEADD(MONTH, -2, DATE_TRUNC(MONTH, CURRENT_DATE())))
        AND (TRY_TO_DATE(traffic_date) < DATEADD(MONTH, 0, DATE_TRUNC(MONTH, CURRENT_DATE())))
        AND (site_section_5_evar_name <> 'dGhlLXNlbW')
    )
    GROUP BY 'web', EXTRACT(YEAR FROM TRY_TO_DATE(traffic_date)), EXTRACT(MONTH FROM TRY_TO_DATE(traffic_date)), country_name

    UNION

    SELECT 
        'app' as source,
        EXTRACT(YEAR FROM TRY_TO_DATE(traffic_date)) as year_y,
        EXTRACT(MONTH FROM TRY_TO_DATE(traffic_date)) as month_m,
        country_name,
        SUM(CASE 
            WHEN ((LOWER(page_name) LIKE 'article%') AND (page_name <> 'Article') AND (page_name <> 'ArticleView')) 
            THEN (CASE WHEN (post_page_event = 0) THEN 1 ELSE 0 END) 
            ELSE 0 
        END) as page_view_count,
        COUNT(DISTINCT visits) as visit_count,
        COUNT(DISTINCT visitor_id) as unique_visitor_count
    FROM monthly_app_summary_parquet a
    WHERE (
        (LOWER(page_name) LIKE 'article%')
        AND (page_name <> 'Article')
        AND (page_name <> 'ArticleView')
        AND ((country_name <> '') OR (country_name IS NOT NULL))
        AND (TRY_TO_DATE(traffic_date) >= DATEADD(MONTH, -2, DATE_TRUNC(MONTH, CURRENT_DATE())))
        AND (TRY_TO_DATE(traffic_date) < DATEADD(MONTH, 0, DATE_TRUNC(MONTH, CURRENT_DATE())))
    )
    GROUP BY 'app', EXTRACT(YEAR FROM TRY_TO_DATE(traffic_date)), EXTRACT(MONTH FROM TRY_TO_DATE(traffic_date)), country_name
)
ORDER BY source DESC, year_y DESC, month_m DESC, unique_visitor_count DESC
