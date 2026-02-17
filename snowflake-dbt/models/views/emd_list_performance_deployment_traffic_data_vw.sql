{{ config(materialized='view') }}

WITH metadata_info AS (
    SELECT
        'Dotcom Article' AS source_name,
        sitecore_id
    FROM article_info
    WHERE title_text <> ''
    
    UNION ALL
    
    SELECT
        CASE 
            WHEN SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions') 
            THEN 'Dotcom Blog' 
            WHEN SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog' 
            THEN 'Dotcom NAM Blog' 
            ELSE 'Dotcom Blog' 
        END AS source_name,
        sitecore_identifier AS sitecore_id
    FROM sitecore_blog_info
    WHERE blog_title_text <> ''
    
    UNION ALL
    
    SELECT
        'Dotcom UB_Page' AS source_name,
        sitecore_id
    FROM sitecore_ub_info
    WHERE title <> '' 
        AND (content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies') 
             OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights') 
             OR (SPLIT_PART(full_page_url, '/', 6) = 'our-insights' 
                 AND SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')))
),

overall_read_email AS (
    SELECT
        dt,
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
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS global_reads,
        COUNT(DISTINCT visitor_id) AS global_readers
    FROM article_practice_summary a
    WHERE sitecore_id <> '' 
        AND LOWER(site_section_2_name) <> 'alumni' 
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
        AND last_touch_marketing_channel_name <> '' 
        AND device_type <> '' 
        AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
             OR post_evar88_ua_text IS NULL) 
        AND last_touch_marketing_channel_name = 'Email'
    GROUP BY dt, newsletter_name
),

insights_total_reads_web AS (
    SELECT
        dt,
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
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS insight_reads,
        COUNT(DISTINCT visitor_id) AS insight_readers
    FROM article_practice_summary a
    INNER JOIN metadata_info m 
        ON a.sitecore_id = m.sitecore_id
    WHERE a.sitecore_id <> '' 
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
    GROUP BY dt, newsletter_name
),

final_list_perf_data AS (
    SELECT
        o.dt,
        o.newsletter_name,
        o.global_reads,
        o.global_readers,
        i.insight_reads,
        i.insight_readers,
        com.com_readers,
        com.com_reads,
        cl.insight_cl_reads,
        cl_gl.cl_global_reads
    FROM overall_read_email o
    LEFT JOIN insights_total_reads_web i 
        ON o.newsletter_name = i.newsletter_name 
        AND o.dt = i.dt
    LEFT JOIN {{ ref('emd_list_performance_cl_web_data_vw') }} cl 
        ON o.newsletter_name = cl.newsletter_name 
        AND o.dt = cl.dt
    LEFT JOIN emd_list_performance_cl_global_reads_vw cl_gl 
        ON o.newsletter_name = cl_gl.newsletter_name 
        AND o.dt = cl_gl.dt
    LEFT JOIN emd_list_performance_com_data_vw com 
        ON o.newsletter_name = com.newsletter_name 
        AND o.dt = com.dt
),

n_code_mapping AS (
    SELECT DISTINCT
        SPLIT_PART(list, ',', 1) AS list_name,
        business_function,
        UPPER(CASE 
            WHEN ncodes IS NULL OR ncodes = '' OR ncodes = 'alerts' 
            THEN 'ALERTS' 
            ELSE ncodes 
        END) AS N_CODE
    FROM emd_ncodes_mapping_table
    WHERE CASE 
            WHEN ncodes IS NULL OR ncodes = '' 
            THEN 'ALERTS' 
            ELSE ncodes 
        END NOT IN ('N18', 'N07', 'N13') 
        AND list <> ''
)

SELECT
    dt,
    newsletter_name,
    CASE 
        WHEN newsletter_name = 'Other' 
        THEN 'Other' 
        ELSE mapp.business_function 
    END AS email_list,
    mapp.N_CODE AS n_code,
    global_reads,
    global_readers,
    insight_reads,
    insight_readers,
    com_readers,
    com_reads,
    insight_cl_reads,
    cl_global_reads
FROM final_list_perf_data t_data
LEFT JOIN n_code_mapping mapp 
    ON UPPER(SPLIT_PART(newsletter_name, '_', 1)) = mapp.N_CODE
