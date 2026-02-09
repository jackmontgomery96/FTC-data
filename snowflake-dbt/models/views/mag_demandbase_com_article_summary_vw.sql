{{ config(materialized='view') }}

WITH date_table AS (
    SELECT 
        week_begin_date,
        full_date,
        year
    FROM rdl_date_table
    WHERE year >= 2023
),
organization_domain AS (
    SELECT * FROM (
        SELECT 
            o.organization_name,
            d.domain_name,
            o.client_opportunity_map_indicator,
            ROW_NUMBER() OVER (PARTITION BY domain_name ORDER BY o.client_opportunity_map_indicator DESC) AS rn
        FROM organization_domain_reference d
        INNER JOIN organization_account o ON o.organization_identifier = d.account_identifier
        WHERE NOT (LOWER(TRIM(o.organization_name)) LIKE '%mckinsey%')
    )
    WHERE rn = 1
)
SELECT 
    year_y,
    month_m,
    sitecore_id,
    title_text,
    publish_date,
    COUNT(DISTINCT visitor_id) AS visitors,
    SUM(pv) AS PV
FROM (
    SELECT 
        REPLACE(REPLACE(sitecore_evar_id, '{', ''), '}', '') AS sitecore_id,
        title_text,
        best_guess_publication_date AS publish_date,
        visitor_id,
        dt AS activity_date,
        YEAR(TRY_CAST(dt AS DATE)) AS year_y,
        MONTH(TRY_CAST(dt AS DATE)) AS month_m,
        CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS PV
    FROM web_hit_data w
    INNER JOIN date_table dt ON dt.full_date = CAST(w.dt AS DATE)
    LEFT JOIN (
        SELECT 
            LOWER(domain_name) AS domain_name,
            MAX(client_opportunity_map_indicator) AS COM_ID
        FROM organization_domain
        GROUP BY LOWER(domain_name)
    ) od ON LOWER(w.web_site_name) = LOWER(od.domain_name)
    INNER JOIN article_info c ON w.sitecore_evar_id = c.sitecore_id
    WHERE 
        CAST(w.dt AS DATE) >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE()))
        AND CAST(w.dt AS DATE) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE()))
        AND od.COM_ID = 1
        AND NOT (LOWER(marketing_alias_name) LIKE '%accenture%')
        AND NOT (LOWER(od.domain_name) LIKE '%accenture%')
        AND NOT (LOWER(od.domain_name) LIKE '%mckinsey%')
        AND exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND marketing_alias_name IS NOT NULL
        AND marketing_alias_name <> ' '
        AND marketing_alias_name <> ''
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
        AND site_section_5_evar_name <> 'dGhlLXNlbW'
        AND post_evar88 NOT IN (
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
        )
)
GROUP BY year_y, month_m, sitecore_id, title_text, publish_date
