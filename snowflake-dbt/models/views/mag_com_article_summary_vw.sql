{{ config(materialized='view') }}

WITH date_table AS (
    SELECT 
        week_begin_date,
        full_date,
        year
    FROM rdl_date_table
    WHERE year >= 2023
),
web_hit AS (
    SELECT 
        SUBSTR(report_suite_time, 1, 10) AS activity_date,
        YEAR(w.dt::DATE) AS year_y,
        MONTH(w.dt::DATE) AS month_m,
        REPLACE(REPLACE(sitecore_evar_id, '}', ''), '{', '') AS sitecore_id,
        MONTH(w.dt::DATE) AS month_number,
        report_suite_time,
        post_page_event,
        CASE 
            WHEN TRIM(smartshare_evar_id_text) = '' OR smartshare_evar_id_text IS NULL 
            THEN post_evar86 
            ELSE smartshare_evar_id_text 
        END AS contact_identifier
    FROM web_hit_data w
    INNER JOIN date_table d ON d.full_date = w.dt::DATE
    WHERE w.dt::DATE >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE()))
        AND w.dt::DATE < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE()))
        AND smartshare_evar_id_text <> ''
        AND exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND post_page_event = 0
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
        AND post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)')
        AND site_section_5_evar_name <> 'dGhlLXNlbW'
),
organization_domain AS (
    SELECT *
    FROM (
        SELECT 
            o.organization_name,
            dom.domain_name,
            o.client_opportunity_map_indicator,
            ROW_NUMBER() OVER (PARTITION BY dom.domain_name ORDER BY o.client_opportunity_map_indicator DESC) AS rn
        FROM organization_domain_reference dom
        INNER JOIN organization_account o ON o.organization_identifier = dom.account_identifier
        WHERE NOT LOWER(TRIM(o.organization_name)) LIKE '%mckinsey%'
    )
    WHERE rn = 1
),
demandbase_data AS (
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
            w.dt AS activity_date,
            YEAR(w.dt::DATE) AS year_y,
            MONTH(w.dt::DATE) AS month_m,
            CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS PV
        FROM web_hit_data w
        INNER JOIN date_table d_inner ON d_inner.full_date = w.dt::DATE
        LEFT JOIN (
            SELECT 
                LOWER(domain_name) AS domain_name,
                MAX(client_opportunity_map_indicator) AS COM_ID
            FROM organization_domain
            GROUP BY LOWER(domain_name)
        ) domain_map ON LOWER(w.web_site_name) = LOWER(domain_map.domain_name)
        INNER JOIN article_info c ON w.sitecore_evar_id = c.sitecore_id
        WHERE w.dt::DATE >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE()))
            AND w.dt::DATE < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE()))
            AND COM_ID = 1
            AND NOT LOWER(marketing_alias_name) LIKE '%accenture%'
            AND NOT LOWER(domain_map.domain_name) LIKE '%accenture%'
            AND NOT LOWER(domain_map.domain_name) LIKE '%mckinsey%'
            AND exclude_hit = 0
            AND hit_source NOT IN (5, 7, 8, 9)
            AND marketing_alias_name IS NOT NULL
            AND marketing_alias_name <> ' '
            AND marketing_alias_name <> ''
            AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
            AND post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)')
    )
    GROUP BY year_y, month_m, sitecore_id, title_text, publish_date
),
vuture_data AS (
    SELECT 
        YEAR(h.activity_date::DATE) AS year_y,
        MONTH(h.activity_date::DATE) AS month_m,
        a.sitecore_id,
        a.title_text,
        best_guess_publication_date AS publish_date,
        COUNT(DISTINCT parent_contact_identifier) AS visitors,
        COUNT(*) AS PV
    FROM web_hit h
    INNER JOIN article_info a ON h.sitecore_id = a.sitecore_id
    INNER JOIN (
        SELECT 
            contact_identifier,
            c.transform_organization_identifier AS parent_contact_identifier
        FROM organization_contact c
        INNER JOIN organization_account o ON o.organization_identifier = c.transform_organization_identifier
        WHERE c.contact_record_type_name <> 'Firm Contact'
            AND o.client_opportunity_map_indicator = 1
            AND (NOT LOWER(TRIM(o.organization_name)) LIKE '%mckinsey%' 
                 OR NOT LOWER(TRIM(c.transform_company_name)) LIKE '%mckinsey%')
    ) c ON c.contact_identifier = h.contact_identifier
    WHERE h.activity_date::DATE >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE()))
        AND h.activity_date::DATE < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE()))
    GROUP BY YEAR(h.activity_date::DATE), MONTH(h.activity_date::DATE), a.sitecore_id, title_text, best_guess_publication_date
)
SELECT 
    CONCAT(year_y::VARCHAR, '-', month_m::VARCHAR) AS year_month,
    sitecore_id,
    title_text,
    publish_date::DATE AS publish_date,
    SUM(visitors) AS visitor_count,
    SUM(PV) AS page_view_count
FROM (
    SELECT * FROM demandbase_data
    UNION
    SELECT * FROM vuture_data
) a
GROUP BY year_y, month_m, sitecore_id, title_text, publish_date
ORDER BY SUM(PV) DESC
