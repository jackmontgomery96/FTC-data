{{ config(materialized='view') }}

WITH COM_Traffic_CTE AS (
    SELECT
        dt,
        newsletter_name,
        BusinessGroup,
        COUNT(DISTINCT visitor_id) AS readers,
        SUM(pv) AS PV
    FROM (
        SELECT
            CASE 
                WHEN client_opportunity_map_indicator = 1 
                     AND NOT LOWER(d.domain_name) LIKE '%accenture%' 
                     AND NOT LOWER(marketing_alias_name) LIKE '%accenture%' 
                     AND NOT LOWER(d.domain_name) LIKE '%mckinsey%' 
                THEN 'COM'
                WHEN LOWER(marketing_alias_name) LIKE '%mckinsey%' 
                     OR LOWER(web_site_name) LIKE '%mckinsey%' 
                THEN 'MCK'
                WHEN LOWER(marketing_alias_name) LIKE '%deloitte%' 
                     OR LOWER(web_site_name) LIKE '%deloitte%'
                     OR LOWER(marketing_alias_name) LIKE 'boston consulting%' 
                     OR LOWER(web_site_name) LIKE 'bcg.%' 
                     OR LOWER(web_site_name) LIKE 'bcgdv.%'
                     OR (LOWER(marketing_alias_name) LIKE 'bain%' 
                         AND (LOWER(web_site_name) LIKE '%bain.%' OR LOWER(web_site_name) LIKE '%bain-%'))
                     OR LOWER(marketing_alias_name) LIKE '%accenture%' 
                     OR LOWER(web_site_name) LIKE '%accenture%'
                     OR LOWER(marketing_alias_name) = 'ey' 
                     OR LOWER(web_site_name) LIKE 'ey.%'
                     OR LOWER(marketing_alias_name) = 'pwc' 
                     OR LOWER(web_site_name) LIKE 'pwc.%'
                     OR LOWER(marketing_alias_name) LIKE '%kpmg%' 
                     OR LOWER(web_site_name) LIKE '%kpmg%' 
                THEN 'COMPETITORS'
                WHEN audience_category_name = 'Education' 
                THEN 'EDUCATION'
                WHEN audience_category_name = 'Government' 
                THEN 'GOVERNMENT'
                WHEN revenue_range_category IN ('$1 - $1M', '$1M - $5M', '$5M - $10M', '$10M - $25M', '$25M - $50M', '$50M - $100M', '$100M - $250M', '$250M - $500M', '$500M - $1B') 
                THEN 'BELOW 1B$'
                WHEN revenue_range_category IN ('$1B - $2.5B', '$2.5B - $5B', 'Over $5B') 
                THEN 'OVER 1B$'
                ELSE 'OTHER (SMB/MidMarket)' 
            END AS BusinessGroup,
            visitor_id,
            dt,
            sitecore_evar_id,
            CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS PV,
            CASE 
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-des-mip-mck', 'spansl-eml-nsl--mck-ext-----', 'mgp_opr-eml-nsl-spansl-mgp-glb--') 
                THEN 'n49_destacados'
                WHEN TRIM(campaign_id_evar_text) = 'other-eml-dni-mip-mck' 
                THEN 'n44_intersection'
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-ofl-mip-mck', 'mgp_opr-eml-nsl-ofl-mgp-glb--', 'mgp_cfas-eml-nsl-ofl-mgp-glb--') 
                THEN 'n43_leadingoff'
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-cls-mip-mck', 'mgp_opr-eml-nsl-cls-mgp-glb--', 'mgp_cfas-eml-nsl-cls-mgp-glb--') 
                THEN 'n04_mckinsey_classics'
                WHEN TRIM(campaign_id_evar_text) IN ('mgp_cfas-eml-nsl-mkq-mgp-glb--', 'mgp_opr-eml-nsl-mkq-mgp-glb--') 
                THEN 'N32_mckinsey_quaterly'
                WHEN TRIM(campaign_id_evar_text) IN ('fivefifty-eml-alt-mkq-mck', 'mgp_opr-eml-nsl-fivefifty-mgp-glb--', 'mgp_cfas-eml-nsl-fivefifty-mgp-glb--') 
                THEN 'n39_mckinsey_quarterly_five_fifity'
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-nsl-mip-mck', 'mgp_opr-eml-nsl-mhl-mgp-glb--') 
                THEN 'n02_highlights'
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-onp-mip-mck', 'mgp_opr-eml-nsl-omcknsl-mgp-glb--', 'mgp_cfas-eml-nsl-omcknsl-mgp-glb--', 'omcknsl-eml-nsl--mck-ext-----') 
                THEN 'n42_onlymckinsey'
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-rld-mip-mck', 'mgp_opr-eml-nsl-rld-mgp-glb--', 'mgp_cfas-eml-nsl-rld-mgp-glb--') 
                THEN 'n50_readersleaders'
                WHEN TRIM(campaign_id_evar_text) LIKE '%dre%' OR TRIM(campaign_id_evar_text) LIKE '%wkndrd%' 
                THEN 'n46_weekendread'
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-nxn-mip-mck', 'mgp_opr-eml-nsl-nxn-mgp-glb--') 
                THEN 'n41_nextnormal'
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-shl-mip-mck', 'mgp_opr-eml-nsl-shl-mgp-glb--', 'mgp_cfas-eml-nsl-shl-mgp-glb--') 
                THEN 'n40_shortlist'
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-chr-mip-mck', 'mgp_opr-eml-nsl-chr-mgp-glb--') 
                THEN 'n47_charts'
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-ttn-mip-mck', 'mgp_opr-eml-nsl-ttn-mgp-glb--') 
                THEN 'n03_top_ten'
                WHEN TRIM(campaign_id_evar_text) LIKE '%eml-nsl-mst-mck-ext%' 
                THEN 'n58_insights_to_impact'
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-mtg-mip-mck', 'mgp_opr-eml-nsl-mtg-mgp-glb--') 
                THEN 'n52_mind_the_gap'
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-dtp-mip-mck', 'mgp_opr-eml-nsl-dtp-mgp-glb--') 
                THEN 'n54_data_points'
                WHEN TRIM(campaign_id_evar_text) IN ('other-eml-aeh-mip-mck', 'arbnsl-eml-nsl--mck-ext-----', 'mgp_opr-eml-nsl-arbnsl-mgp-glb--') 
                THEN 'n51_arabic_highlight'
                WHEN TRIM(campaign_id_evar_text) IN ('portnsl-eml-nsl--mck-ext-----', 'mgp_opr-eml-nsl-portnsl-mgp-glb--') 
                THEN 'n56_destaques'
                WHEN TRIM(campaign_id_evar_text) IN ('moll-eml-alr--mck-ext---mfmck--n62-', 'mgp_opr-eml-nsl-moll-mgp-glb--') 
                THEN 'n62_mckinseyonlives&legacies'
                WHEN TRIM(campaign_id_evar_text) IN ('mangguide-eml-nsl--mck-ext--e1-emlguide--n59', 'mgp_opr-eml-gui-mangguide-mgp-glb--em_nslreg', 'mgp_opr-eml-gui-mangguide-mgp-glb--em_1', 'mgp_opr-eml-gui-mangguide-mgp-glb--em_2', 'mgp_opr-eml-gui-mangguide-mgp-glb--em_3', 'mgp_opr-eml-gui-mangguide-mgp-glb--em_4', 'mgp_opr-eml-gui-mangguide-mgp-glb--em_5', 'mgp_opr-eml-gui-mangguide-mgp-glb--em_6', 'mgp_opr-eml-gui-mangguide-mgp-glb--em_7', 'mangguide-eml-nsl--mck-ext--e2-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e4-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e3-emlguide--n59', 'probguide-eml-nsl--mck-ext--e1-emlguide--n59', 'excelguide-eml-nsl--mck-ext--e1-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e5-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e6-emlguide--n59', 'confirmguide-eml-nslreg--mck-ext--mangguide-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e7-emlguide--n59') 
                THEN 'n59_managing_yourself_others'
                WHEN TRIM(campaign_id_evar_text) LIKE '%excelguide%' 
                THEN 'n60_excelling_as_a_leader'
                WHEN TRIM(campaign_id_evar_text) LIKE '%probguide%' 
                THEN 'n61_problem_solving'
                WHEN TRIM(campaign_id_evar_text) = 'davos2025-eml-alt-mck-pub-ext-2501--davosdaily----' 
                THEN 'n63_davos'
                WHEN TRIM(campaign_id_evar_text) IN ('confirmguide-eml-nslreg--mck-ext--unstuckguide-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e2-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e3-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e4-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e5-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e6-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e7-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e1-emlguide--n64', 'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_1', 'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_2', 'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_3', 'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_4', 'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_5', 'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_6', 'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_7', 'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_nslreg') 
                THEN 'n64_getting_unstuck'
                WHEN TRIM(campaign_id_evar_text) LIKE '%eml-alt%' 
                THEN 'Alerts'
                ELSE 'Other' 
            END AS newsletter_name
        FROM web_hit_data w
        LEFT JOIN (
            SELECT *
            FROM (
                SELECT
                    o.organization_name,
                    d.domain_name,
                    o.client_opportunity_map_indicator,
                    ROW_NUMBER() OVER (PARTITION BY domain_name ORDER BY o.client_opportunity_map_indicator DESC) AS rn
                FROM organization_domain_reference d
                INNER JOIN (
                    SELECT
                        organization_name,
                        organization_identifier,
                        CASE 
                            WHEN organization_identifier IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0') 
                            THEN 0 
                            ELSE client_opportunity_map_indicator 
                        END AS client_opportunity_map_indicator
                    FROM organization_account
                ) o ON o.organization_identifier = d.account_identifier
            )
            WHERE rn = 1
        ) d ON LOWER(w.web_site_name) = LOWER(d.domain_name)
        WHERE exclude_hit = 0 
            AND hit_source NOT IN (5, 7, 8, 9) 
            AND dt >= DATEADD('month', -1, DATE_TRUNC('month', CURRENT_DATE))
            AND dt <= DATEADD('day', -1, DATE_TRUNC('month', CURRENT_DATE))
            AND marketing_alias_name IS NOT NULL 
            AND user_server IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com') 
            AND TRIM(marketing_alias_name) <> '' 
            AND marketing_alias_name <> '" "' 
            AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
                 OR post_evar88 IS NULL) 
            AND last_touch_marketing_channel_name = 'Email' 
            AND LOWER(TRIM(campaign_id_evar_text)) <> 'app' 
            AND LOWER(TRIM(article_source_evar_name)) <> 'mgi in the news' 
            AND (LOWER(TRIM(page_type_evar_name)) IN ('article', 'mq page', 'mgi page', 'article - about us') 
                 OR LOWER(TRIM(site_section_2_evar_name)) = 'featured-insights' 
                 OR (LOWER(TRIM(site_section_4_evar_name)) = 'our-insights' 
                     AND LOWER(TRIM(site_section_2_evar_name)) IN ('industries', 'business-functions', 'capabilities'))) 
            AND browser_id NOT IN (4013648986, 4201132029, 1132913199, 1810262866)
    ) X
    GROUP BY dt, BusinessGroup, newsletter_name
)

SELECT
    dt,
    newsletter_name,
    readers AS com_readers,
    PV AS com_reads
FROM COM_Traffic_CTE
WHERE BusinessGroup = 'COM'
