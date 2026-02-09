{{ config(materialized='view') }}

WITH COM_Traffic_CTE AS (
    SELECT
        dt,
        deployment_id_epsilon_evar_id,
        BusinessGroup,
        COUNT(DISTINCT visitor_id) AS readers,
        SUM(pv) AS PV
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
                    OR (
                        LOWER(marketing_alias_name) LIKE 'bain%'
                        AND (
                            LOWER(web_site_name) LIKE '%bain.%'
                            OR LOWER(web_site_name) LIKE '%bain-%'
                        )
                    )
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
                    '$1 - $1M','$1M - $5M','$5M - $10M','$10M - $25M',
                    '$25M - $50M','$50M - $100M','$100M - $250M',
                    '$250M - $500M','$500M - $1B'
                ) THEN 'BELOW 1B$'
                WHEN revenue_range_category IN (
                    '$1B - $2.5B','$2.5B - $5B','Over $5B'
                ) THEN 'OVER 1B$'
                ELSE 'OTHER (SMB/MidMarket)'
            END AS BusinessGroup,
            visitor_id,
            dt,
            sitecore_evar_id,
            CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS pv,
            deployment_id_epsilon_evar_id
        FROM web_hit_data w
        LEFT JOIN (
            SELECT *
            FROM (
                SELECT
                    o.organization_name,
                    d.domain_name,
                    o.client_opportunity_map_indicator,
                    ROW_NUMBER() OVER (
                        PARTITION BY d.domain_name
                        ORDER BY o.client_opportunity_map_indicator DESC
                    ) AS rn
                FROM organization_domain_reference d
                INNER JOIN (
                    SELECT
                        organization_name,
                        organization_identifier,
                        CASE
                            WHEN organization_identifier IN (
                                '0018X00003EQ3uvQAD',
                                '001o000000DiLKWAA3',
                                '001o000000xG6WUAA0'
                            )
                            THEN 0
                            ELSE client_opportunity_map_indicator
                        END AS client_opportunity_map_indicator
                    FROM organization_account
                ) o
                ON o.organization_identifier = d.account_identifier
            )
            WHERE rn = 1
        ) d
        ON LOWER(w.web_site_name) = LOWER(d.domain_name)
        WHERE
            exclude_hit = 0
            AND hit_source NOT IN (5,7,8,9)
            AND dt >= TO_VARCHAR(
                DATEADD(
                    MONTH, -1,
                    DATE_TRUNC(MONTH, CURRENT_DATE())
                )
            )
            AND dt <= TO_VARCHAR(
                DATEADD(
                    DAY, -1,
                    DATE_TRUNC(MONTH, CURRENT_DATE())
                )
            )
            AND marketing_alias_name IS NOT NULL
            AND TRIM(marketing_alias_name) <> ''
            AND marketing_alias_name <> '" "'
            AND user_server IN (
                'www.mckinsey.com',
                'www.mckinsey.com.br',
                'www.mckinsey.de',
                'covid-tracker.mckinsey.com'
            )
            AND (
                post_evar88 IS NULL
                OR post_evar88 NOT IN (
                    'iPhone MckinseyInsightsApp',
                    'Android Mobile MckinseyInsightsApp',
                    'iPad MckinseyInsightsApp',
                    'MckinseyInsightsApp',
                    'Android MckinseyInsightsApp',
                    'amazon-kendra',
                    'amazon-QBusiness'
                )
            )
            AND last_touch_marketing_channel_name = 'Email'
            AND LOWER(TRIM(campaign_id_evar_text)) <> 'app'
            AND LOWER(TRIM(article_source_evar_name)) <> 'mgi in the news'
            AND (
                LOWER(TRIM(page_type_evar_name)) IN (
                    'article','mq page','mgi page','article - about us'
                )
                OR LOWER(TRIM(site_section_2_evar_name)) = 'featured-insights'
                OR (
                    LOWER(TRIM(site_section_4_evar_name)) = 'our-insights'
                    AND LOWER(TRIM(site_section_2_evar_name)) IN (
                        'industries','business-functions','capabilities'
                    )
                )
                OR page_url_text LIKE '%www.mckinsey.com/~/media/mckinsey/email%'
            )
            AND browser_id NOT IN (
                4013648986,4201132029,1132913199,1810262866
            )
    ) X
    GROUP BY dt, BusinessGroup, deployment_id_epsilon_evar_id
)
SELECT
    dt,
    deployment_id_epsilon_evar_id,
    readers AS com_readers,
    PV AS com_reads
FROM COM_Traffic_CTE
WHERE BusinessGroup = 'COM'
