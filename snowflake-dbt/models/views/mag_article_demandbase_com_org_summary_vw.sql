{{ config(materialized='view') }}

WITH org_from_vuture AS (
    SELECT 
        organization_name,
        client_opportunity_map_indicator,
        organization_identifier 
    FROM (
        marketing_activity ma 
        INNER JOIN (
            SELECT 
                c.transform_company_name,
                CASE 
                    WHEN o.organization_identifier IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0') 
                    THEN 0 
                    ELSE o.client_opportunity_map_indicator 
                END AS client_opportunity_map_indicator,
                o.organization_name,
                o.organization_identifier,
                c.organization_identifier AS cont_org_identifier,
                c.contact_identifier
            FROM organization_contact c 
            LEFT JOIN organization_account o ON o.organization_identifier = c.transform_organization_identifier
        ) c ON c.contact_identifier = ma.clientlink_contact_identifier
    )
),
vuture_org_count AS (
    SELECT 
        organization_identifier,
        organization_name,
        client_opportunity_map_indicator,
        COUNT(*) AS pv
    FROM org_from_vuture 
    GROUP BY organization_identifier, organization_name, client_opportunity_map_indicator 
    ORDER BY organization_identifier ASC, organization_name ASC, client_opportunity_map_indicator ASC
),
organization_data AS (
    SELECT 
        CASE 
            WHEN v.organization_identifier IS NULL THEN o.organization_name 
            ELSE v.organization_name 
        END AS organization_name,
        CASE 
            WHEN v.organization_identifier IS NULL THEN o.client_opportunity_map_indicator 
            ELSE v.client_opportunity_map_indicator 
        END AS client_opportunity_map_indicator,
        CASE 
            WHEN v.organization_identifier IS NULL THEN o.organization_identifier 
            ELSE v.organization_identifier 
        END AS organization_identifier,
        CASE 
            WHEN v.organization_identifier IS NULL THEN 0 
            ELSE v.pv 
        END AS vuture_page_view
    FROM (
        SELECT 
            organization_name,
            organization_identifier,
            CASE 
                WHEN organization_identifier IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0') 
                THEN 0 
                ELSE client_opportunity_map_indicator 
            END AS client_opportunity_map_indicator
        FROM organization_account
    ) o 
    LEFT JOIN vuture_org_count v ON o.organization_identifier = v.organization_identifier
),
organization_domain AS (
    SELECT * 
    FROM (
        SELECT 
            o.organization_name,
            d.domain_name,
            o.client_opportunity_map_indicator,
            vuture_page_view,
            ROW_NUMBER() OVER (
                PARTITION BY domain_name 
                ORDER BY o.client_opportunity_map_indicator DESC, vuture_page_view DESC, o.organization_name ASC
            ) AS rn
        FROM organization_domain_reference d 
        INNER JOIN organization_data o ON o.organization_identifier = d.account_identifier
    ) v 
    WHERE v.rn = 1
)
SELECT 
    CONCAT(CAST(year_y AS VARCHAR), '-', CAST(month_m AS VARCHAR)) AS year_month,
    organization_name,
    COUNT(DISTINCT visitor_id) AS visitors,
    SUM(pv) AS PV
FROM (
    SELECT 
        d.organization_name,
        YEAR(dt::DATE) AS year_y,
        MONTH(dt::DATE) AS month_m,
        title_text,
        visitor_id,
        company_name,
        sitecore_evar_id,
        CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS PV
    FROM web_hit_data w 
    LEFT JOIN organization_domain d ON LOWER(w.web_site_name) = LOWER(d.domain_name)
    INNER JOIN article_info ai ON w.sitecore_evar_id = ai.sitecore_id
    INNER JOIN (
        SELECT week_begin_date, full_date 
        FROM rdl_date_table 
        WHERE year >= 2023
    ) dt ON dt.full_date = w.dt::DATE
    WHERE client_opportunity_map_indicator = 1
        AND NOT (LOWER(d.domain_name) LIKE '%accenture%')
        AND NOT (LOWER(w.marketing_alias_name) LIKE '%accenture%')
        AND dt::DATE >= DATEADD('month', -1, DATE_TRUNC('month', CURRENT_DATE()))
        AND dt::DATE < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE()))
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
        AND exclude_hit = 0
        AND NOT (hit_source IN (5, 7, 8, 9))
        AND marketing_alias_name IS NOT NULL
        AND marketing_alias_name <> ' '
        AND marketing_alias_name <> ''
        AND marketing_alias_name <> '" "'
        AND (
            NOT (post_evar88 IN (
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
            )) 
            OR post_evar88 IS NULL
        )
        AND site_section_5_evar_name <> 'dGhlLXNlbW'
) X 
GROUP BY year_y, month_m, organization_name 
ORDER BY pv DESC
