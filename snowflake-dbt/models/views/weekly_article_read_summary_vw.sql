{{ config(materialized='view') }}

SELECT
    DATE_TRUNC('week', d.full_date) AS week_start_date,
    SUM(CASE WHEN w.post_page_event = 0 THEN 1 ELSE 0 END) AS page_views
FROM
    WEB_HIT_DATA w
INNER JOIN
    ARTICLE_INFO ai ON w.sitecore_evar_id = ai.sitecore_id
INNER JOIN
    RDL_DATE_TABLE d ON CAST(w.dt AS DATE) = d.full_date
WHERE
    w.exclude_hit = 0
    AND w.hit_source NOT IN (5, 7, 8, 9)
    AND w.dt >= DATEADD('day', -8, DATE_TRUNC('week', CURRENT_DATE()))
    AND w.dt <= DATEADD('day', -2, DATE_TRUNC('week', CURRENT_DATE()))
    AND LOWER(w.user_server) IN (
        'www.mckinsey.com',
        'www.mckinsey.com.br',
        'www.mckinsey.de',
        'covid-tracker.mckinsey.com',
        'www.mckinsey.org'
    )
    AND (
        w.post_evar88 NOT IN (
            'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 
            'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 
            'amazon-kendra', 'amazon-QBusiness', 
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
        )
        OR w.post_evar88 IS NULL
    ) 
    AND NOT (ai.url_text LIKE '%in-the-news%') 
    AND LOWER(ai.content_type) = 'article'
GROUP BY DATE_TRUNC('week', d.full_date)
