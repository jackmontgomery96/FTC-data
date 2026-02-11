{{ config(materialized='view') }}

WITH ranked_data AS (
    SELECT
        organization_name,
        sitecore_evar_id,
        visitor_id,
        dt,
        url,
        BusinessGroup,
        SUM(PV) AS page_view
    FROM (
        SELECT
            CASE
                WHEN (
                    client_opportunity_map_indicator = 1
                    AND NOT (LOWER(d.domain_name) LIKE '%accenture%')
                    AND NOT (LOWER(marketing_alias_name) LIKE '%accenture%')
                    AND NOT (LOWER(d.domain_name) LIKE '%mckinsey%')
                ) THEN 'COM'
                WHEN (
                    LOWER(marketing_alias_name) LIKE '%mckinsey%'
                    OR LOWER(web_site_name) LIKE '%mckinsey%'
                ) THEN 'MCK'
                WHEN (
                    LOWER(marketing_alias_name) LIKE '%deloitte%'
                    OR LOWER(web_site_name) LIKE '%deloitte%'
                    OR LOWER(marketing_alias_name) LIKE 'boston consulting%'
                    OR LOWER(web_site_name) LIKE 'bcg.%'
                    OR LOWER(web_site_name) LIKE 'bcgdv.%'
                    OR LOWER(marketing_alias_name) LIKE 'bain%'
                    OR LOWER(web_site_name) LIKE '%bain.%'
                    OR LOWER(web_site_name) LIKE '%bain-%'
                    OR LOWER(marketing_alias_name) LIKE '%accenture%'
                    OR LOWER(web_site_name) LIKE '%accenture%'
                    OR LOWER(marketing_alias_name) = 'ey'
                    OR LOWER(web_site_name) LIKE 'ey.%'
                    OR LOWER(marketing_alias_name) = 'pwc'
                    OR LOWER(web_site_name) LIKE 'pwc.%'
                    OR LOWER(marketing_alias_name) LIKE '%kpmg%'
                    OR LOWER(web_site_name) LIKE '%kpmg%'
                ) THEN 'COMPETITORS'
                WHEN audience_category_name = 'Education' THEN 'EDUCATION'
                WHEN audience_category_name = 'Government' THEN 'GOVERNMENT'
                WHEN revenue_range_category IN (
                    '$1 - $1M', '$1M - $5M', '$5M - $10M', '$10M - $25M', '$25M - $50M', '$50M - $100M',
                    '$100M - $250M', '$250M - $500M', '$500M - $1B'
                ) THEN 'BELOW_1B$'
                WHEN revenue_range_category IN (
                    '$1B - $2.5B', '$2.5B - $5B', 'Over $5B'
                ) THEN 'OVER_1B$'
                ELSE 'OTHER (SMB/MidMarket)'
            END AS BusinessGroup,
            b.practice,
            b.source_name,
            CASE
                WHEN Practice IN ('Operations', 'People & Organizational Performance', 'Real Estate') THEN 'Performance & Organizational Health'
                WHEN Practice IN ('Technology Media & Telecommunications', 'McKinsey Digital', 'Growth Marketing & Sales') THEN 'Winning with Technology'
                WHEN Practice IN ('Private Equity & Principal Investors', 'Private Capital') THEN 'Value Creation & Transformation'
                WHEN Practice IN ('Sustainability & Resource Productivity', 'Engineering Construction & Building Materials', 'Agriculture', 'Chemicals', 'Oil & Gas', 'Electric Power & Natural Gas', 'Metals & Mining', 'Packaging & Paper', 'Automotive & Assembly', 'Aerospace & Defense', 'Industrials & Electronics', 'Semiconductors') THEN 'Energy Transition'
                WHEN Practice IN ('Life Sciences', 'Healthcare', 'Public Sector', 'Social Sector', 'Education') THEN 'Lives & Livelihood'
                WHEN Practice IN ('Consumer Packaged Goods', 'Retail', 'Travel Logistics & Transport Infrastructure') THEN 'Customers & Consumers'
                WHEN Practice IN ('Financial Services') THEN 'Financial Sector'
                WHEN source_name IN ('MGI Research', 'McKinsey Institute for Black Economic Mobility', 'McKinsey Health Institute') THEN 'MGI/BEM/MHI'
                ELSE 'Global Publishing Initiatives'
            END AS powerhouse,
            sitecore_evar_id,
            dt,
            visitor_id,
            visits,
            w.url,
            CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS PV,
            d.organization_name,
            d.organization_identifier,
            d.domain_name,
            d.industry_name
        FROM
            web_hit_data w
            LEFT JOIN (
                SELECT *
                FROM (
                    SELECT
                        o.organization_name,
                        d.domain_name,
                        o.client_opportunity_map_indicator,
                        o.organization_identifier,
                        o.industry_name,
                        ROW_NUMBER() OVER (PARTITION BY domain_name ORDER BY o.client_opportunity_map_indicator DESC, o.organization_identifier ASC,o.organization_name ASC) rn
                    FROM
                        organization_domain_reference d
                    INNER JOIN (
                        SELECT
                            organization_name,
                            organization_identifier,
                            CASE
                                WHEN organization_identifier IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0')
                                    THEN 0
                                ELSE client_opportunity_map_indicator
                            END AS client_opportunity_map_indicator,
                            industry_name
                        FROM organization_account
                    ) o ON o.organization_identifier = d.account_identifier
                )
                WHERE rn = 1
            ) d ON LOWER(w.web_site_name) = LOWER(d.domain_name)
            LEFT JOIN metadata_360_vw b ON w.sitecore_evar_id = b.sitecore_id AND NOT (url_text LIKE '%in-the-news%')
        WHERE
                exclude_hit = 0
            AND NOT (hit_source IN (5, 7, 8, 9))
            AND CAST(dt AS DATE) >= DATEADD(month, -12, CURRENT_DATE)
            AND LOWER(user_server) IN (
                'www.mckinsey.com',
                'www.mckinsey.com.br',
                'www.mckinsey.de',
                'covid-tracker.mckinsey.com',
                'www.mckinsey.org'
            )
            AND marketing_alias_name IS NOT NULL
            AND NOT (marketing_alias_name IN (' ', '', '" "'))
            AND NOT (post_evar88 IN (
                'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp',
                'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra'
            ))
            AND exclude_hit = 0
            AND w.web_site_name is not NULL
            AND w.web_site_name != ''
            AND (
                LOWER(site_section_2_evar_name) <> 'alumni'
                OR LOWER(site_section_2_evar_name) <> ''
            )
            AND NOT (browser_id IN (4013648986, 4201132029, 1132913199, 1810262866))
    ) X
    GROUP BY organization_name, sitecore_evar_id, visitor_id, dt, url, BusinessGroup
)
SELECT
    r.organization_name,
    r.BusinessGroup,
    r.sitecore_evar_id,
    r.visitor_id,
    r.url,
    r.dt,
    r.page_view,
    CASE
        WHEN r.BusinessGroup = 'COM' THEN 1
        ELSE 0
    END AS COM_identifier
FROM ranked_data r
