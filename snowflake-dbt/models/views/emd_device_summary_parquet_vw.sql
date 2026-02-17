{{ config(materialized='view') }}

WITH total_reads_web AS (
    SELECT
        dt,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count
    FROM article_practice_summary
    WHERE sitecore_id <> '' 
        AND LOWER(site_section_2_name) <> 'alumni' 
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
        AND last_touch_marketing_channel_name <> '' 
        AND device_type <> '' 
        AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
             OR post_evar88_ua_text IS NULL) 
        AND last_touch_marketing_channel_name = 'Email'
    GROUP BY dt
),

insights_total_reads_web AS (
    SELECT
        dt,
        device_type,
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
        END AS newsletter_name,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count
    FROM article_practice_summary
    WHERE sitecore_id <> '' 
        AND LOWER(site_section_2_name) <> 'alumni' 
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
        AND last_touch_marketing_channel_name <> '' 
        AND device_type <> '' 
        AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
             OR post_evar88_ua_text IS NULL) 
        AND ((LOWER(TRIM(campaign_id_evar_text)) <> 'app' OR LOWER(TRIM(campaign_id_evar_text)) IS NULL) 
             AND (LOWER(TRIM(page_type_evar_name)) IN ('article', 'mq page', 'mgi page', 'article - about us') 
                  OR LOWER(TRIM(site_section_2_name)) = 'featured-insights' 
                  OR (LOWER(TRIM(site_section_4_name)) = 'our-insights' 
                      AND LOWER(TRIM(site_section_2_name)) IN ('industries', 'business-functions', 'capabilities'))) 
             OR page_url_text LIKE '%www.mckinsey.com/~/media/mckinsey/email%') 
        AND last_touch_marketing_channel_name = 'Email'
    GROUP BY device_type, dt, newsletter_name
),

web_device_read_detail AS (
    SELECT
        dt,
        device_type,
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
        END AS newsletter_name,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count
    FROM article_practice_summary a
    WHERE sitecore_id <> '' 
        AND LOWER(site_section_2_name) <> 'alumni' 
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
        AND last_touch_marketing_channel_name <> '' 
        AND device_type <> '' 
        AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
             OR post_evar88_ua_text IS NULL) 
        AND last_touch_marketing_channel_name = 'Email'
    GROUP BY device_type, dt, newsletter_name
),

web_hit_metrics_final AS (
    SELECT DISTINCT
        a.dt,
        a.device_type,
        a.newsletter_name,
        a.page_view_count AS device_page_view_count,
        b.page_view_count AS insights_page_view_count,
        cl_data.page_view_count AS insights_cl_reads
    FROM web_device_read_detail a
    LEFT JOIN insights_total_reads_web b 
        ON a.dt = b.dt 
        AND a.device_type = b.device_type 
        AND a.newsletter_name = b.newsletter_name
    LEFT JOIN {{ ref('emd_device_cl_web_data_vw') }} cl_data 
        ON a.dt = cl_data.dt 
        AND a.device_type = cl_data.device_type 
        AND a.newsletter_name = cl_data.newsletter_name
),

final_platform_results AS (
    SELECT
        f.dt,
        device_type,
        newsletter_name,
        page_view_count AS total_reads,
        device_page_view_count,
        insights_page_view_count,
        insights_cl_reads
    FROM web_hit_metrics_final f
    LEFT JOIN total_reads_web t ON f.dt = t.dt
    
    UNION ALL
    
    SELECT
        dt,
        device_type,
        newsletter_name,
        total_reads,
        device_page_view_count,
        insights_page_view_count,
        insights_cl_reads
    FROM app_email_dashboard_device_summary_parquet_vw
),

n_code_mapping AS (
    SELECT DISTINCT
        business_function,
        CASE 
            WHEN ncodes IS NULL OR ncodes = '' 
            THEN 'ALERTS' 
            ELSE ncodes 
        END AS N_CODE
    FROM emd_ncodes_mapping_table
    WHERE CASE 
            WHEN ncodes IS NULL OR ncodes = '' 
            THEN 'ALERTS' 
            ELSE ncodes 
        END NOT IN ('N18', 'N07', 'N13')
)

SELECT
    dt,
    device_type,
    n_code_mapping.business_function AS email_list,
    total_reads,
    device_page_view_count,
    insights_page_view_count,
    insights_cl_reads
FROM final_platform_results
LEFT JOIN n_code_mapping 
    ON UPPER(SPLIT_PART(final_platform_results.newsletter_name, '_', 1)) = n_code_mapping.N_CODE
WHERE n_code_mapping.business_function <> ''
