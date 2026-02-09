{{ config(materialized='view') }}

WITH
  insights_reads AS (
   SELECT
     dt,
     COALESCE(NULLIF(TRIM(CAST(psid_evar_id AS VARCHAR)), ''), 
              CASE WHEN LENGTH(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1)) <= 8 
                   THEN CAST(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1) AS VARCHAR) 
                   ELSE NULL END) AS combined_psid,
     CASE 
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-des-mip-mck' OR TRIM(campaign_id_evar_text) = 'spansl-eml-nsl--mck-ext-----' THEN 'n49_destacados'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-dni-mip-mck' THEN 'n44_intersection'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-ofl-mip-mck' THEN 'n43_leadingoff'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-cls-mip-mck' THEN 'n04_mckinsey_classics'
       WHEN TRIM(campaign_id_evar_text) = 'fivefifty-eml-alt-mkq-mck' THEN 'n39_mckinsey_quarterly_five_fifity'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-nsl-mip-mck' THEN 'n02_highlights'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-onp-mip-mck' THEN 'n42_onlymckinsey'
       WHEN TRIM(campaign_id_evar_text) = 'omcknsl-eml-nsl--mck-ext-----' THEN 'n42_onlymckinsey'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-rld-mip-mck' THEN 'n50_readersleaders'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-dre-mip-mck' THEN 'n46_dailyread'
       WHEN TRIM(campaign_id_evar_text) = 'wkndrd-eml-nsl-mip-mck-ext-----' THEN 'n46_weekendread'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-nxn-mip-mck' THEN 'n41_nextnormal'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-shl-mip-mck' THEN 'n40_shortlist'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-chr-mip-mck' THEN 'n47_charts'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-ttn-mip-mck' THEN 'n03_top_ten'
       WHEN TRIM(campaign_id_evar_text) LIKE '%eml-nsl-mst-mck-ext%' THEN 'n58_insights_to_impact'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-mtg-mip-mck' THEN 'n52_mind_the_gap'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-dtp-mip-mck' THEN 'n54_data_points'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-aeh-mip-mck' OR TRIM(campaign_id_evar_text) = 'arbnsl-eml-nsl--mck-ext-----' THEN 'n51_arabic_highlight'
       WHEN TRIM(campaign_id_evar_text) = 'portnsl-eml-nsl--mck-ext-----' THEN 'n56_destaques'
       WHEN TRIM(campaign_id_evar_text) = 'moll-eml-alr--mck-ext---mfmck--n62-' THEN 'n62_mckinseyonlives&legacies'
       WHEN TRIM(campaign_id_evar_text) IN ('mangguide-eml-nsl--mck-ext--e1-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e2-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e4-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e3-emlguide--n59', 'probguide-eml-nsl--mck-ext--e1-emlguide--n59', 'excelguide-eml-nsl--mck-ext--e1-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e5-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e6-emlguide--n59', 'confirmguide-eml-nslreg--mck-ext--mangguide-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e7-emlguide--n59') THEN 'n59_managing_yourself_others'
       WHEN TRIM(campaign_id_evar_text) IN ('confirmguide-eml-nslreg--mck-ext--excelguide-emlguide--n60', 'excelguide-eml-nsl--mck-ext--e2-emlguide--n60', 'excelguide-eml-nsl--mck-ext--e6-emlguide--n60', 'excelguide-eml-nsl--mck-ext--e5-emlguide--n60', 'excelguide-eml-nsl--mck-ext--e4-emlguide--n60') THEN 'n60_excelling_as_a_leader'
       WHEN TRIM(campaign_id_evar_text) = 'confirmguide-eml-nslreg--mck-ext--probguide-emlguide--n61' THEN 'n61_problem_solving'
       WHEN TRIM(campaign_id_evar_text) = 'davos2025-eml-alt-mck-pub-ext-2501--davosdaily----' THEN 'n63_davos'
       WHEN TRIM(campaign_id_evar_text) IN ('confirmguide-eml-nslreg--mck-ext--unstuckguide-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e2-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e3-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e4-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e5-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e6-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e7-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e1-emlguide--n64') THEN 'n64_getting_unstuck'
       WHEN TRIM(campaign_id_evar_text) IN ('other-eml-alt-mip-mck', 'other-eml-alt-mkq-mck', 'other-eml-alt-mbl-mck', 'other-eml-alt-mgi-mck', 'other-eml-alt-mcq-mck', 'meetpartners-eml-alt-mck-pub-ext-2501----') THEN 'Alerts'
       ELSE 'Other'
     END AS newsletter_name,
     SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS insight_reads
   FROM web_hit_data
   WHERE sitecore_evar_id <> ''
     AND LOWER(site_section_2_evar_name) <> 'alumni'
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND last_touch_marketing_channel_name <> ''
     AND device_type <> ''
     AND (post_evar88 IS NULL OR post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'))
     AND ((LOWER(TRIM(campaign_id_evar_text)) <> 'app' OR campaign_id_evar_text IS NULL)
          AND (LOWER(TRIM(page_type_evar_name)) IN ('article', 'mq page', 'mgi page', 'article - about us')
               OR LOWER(TRIM(site_section_2_evar_name)) = 'featured-insights'
               OR (LOWER(TRIM(site_section_4_evar_name)) = 'our-insights' AND LOWER(TRIM(site_section_2_evar_name)) IN ('industries', 'business-functions', 'capabilities'))))
     OR page_url_text LIKE '%www.mckinsey.com/~/media/mckinsey/email%'
     AND last_touch_marketing_channel_name = 'Email'
     AND dt >= '2024-01-01'
   GROUP BY dt, newsletter_name, combined_psid
), 
global_reads AS (
   SELECT
     dt,
     COALESCE(NULLIF(TRIM(CAST(psid_evar_id AS VARCHAR)), ''), 
              CASE WHEN LENGTH(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1)) <= 8 
                   THEN CAST(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1) AS VARCHAR) 
                   ELSE NULL END) AS combined_psid,
     CASE 
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-des-mip-mck' OR TRIM(campaign_id_evar_text) = 'spansl-eml-nsl--mck-ext-----' THEN 'n49_destacados'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-dni-mip-mck' THEN 'n44_intersection'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-ofl-mip-mck' THEN 'n43_leadingoff'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-cls-mip-mck' THEN 'n04_mckinsey_classics'
       WHEN TRIM(campaign_id_evar_text) = 'fivefifty-eml-alt-mkq-mck' THEN 'n39_mckinsey_quarterly_five_fifity'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-nsl-mip-mck' THEN 'n02_highlights'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-onp-mip-mck' THEN 'n42_onlymckinsey'
       WHEN TRIM(campaign_id_evar_text) = 'omcknsl-eml-nsl--mck-ext-----' THEN 'n42_onlymckinsey'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-rld-mip-mck' THEN 'n50_readersleaders'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-dre-mip-mck' THEN 'n46_dailyread'
       WHEN TRIM(campaign_id_evar_text) = 'wkndrd-eml-nsl-mip-mck-ext-----' THEN 'n46_weekendread'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-nxn-mip-mck' THEN 'n41_nextnormal'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-shl-mip-mck' THEN 'n40_shortlist'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-chr-mip-mck' THEN 'n47_charts'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-ttn-mip-mck' THEN 'n03_top_ten'
       WHEN TRIM(campaign_id_evar_text) LIKE '%eml-nsl-mst-mck-ext%' THEN 'n58_insights_to_impact'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-mtg-mip-mck' THEN 'n52_mind_the_gap'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-dtp-mip-mck' THEN 'n54_data_points'
       WHEN TRIM(campaign_id_evar_text) = 'other-eml-aeh-mip-mck' OR TRIM(campaign_id_evar_text) = 'arbnsl-eml-nsl--mck-ext-----' THEN 'n51_arabic_highlight'
       WHEN TRIM(campaign_id_evar_text) = 'portnsl-eml-nsl--mck-ext-----' THEN 'n56_destaques'
       WHEN TRIM(campaign_id_evar_text) = 'moll-eml-alr--mck-ext---mfmck--n62-' THEN 'n62_mckinseyonlives&legacies'
       WHEN TRIM(campaign_id_evar_text) IN ('mangguide-eml-nsl--mck-ext--e1-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e2-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e4-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e3-emlguide--n59', 'probguide-eml-nsl--mck-ext--e1-emlguide--n59', 'excelguide-eml-nsl--mck-ext--e1-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e5-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e6-emlguide--n59', 'confirmguide-eml-nslreg--mck-ext--mangguide-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e7-emlguide--n59') THEN 'n59_managing_yourself_others'
       WHEN TRIM(campaign_id_evar_text) IN ('confirmguide-eml-nslreg--mck-ext--excelguide-emlguide--n60', 'excelguide-eml-nsl--mck-ext--e2-emlguide--n60', 'excelguide-eml-nsl--mck-ext--e6-emlguide--n60', 'excelguide-eml-nsl--mck-ext--e5-emlguide--n60', 'excelguide-eml-nsl--mck-ext--e4-emlguide--n60') THEN 'n60_excelling_as_a_leader'
       WHEN TRIM(campaign_id_evar_text) = 'confirmguide-eml-nslreg--mck-ext--probguide-emlguide--n61' THEN 'n61_problem_solving'
       WHEN TRIM(campaign_id_evar_text) = 'davos2025-eml-alt-mck-pub-ext-2501--davosdaily----' THEN 'n63_davos'
       WHEN TRIM(campaign_id_evar_text) IN ('confirmguide-eml-nslreg--mck-ext--unstuckguide-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e2-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e3-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e4-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e5-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e6-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e7-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e1-emlguide--n64') THEN 'n64_getting_unstuck'
       WHEN TRIM(campaign_id_evar_text) IN ('other-eml-alt-mip-mck', 'other-eml-alt-mkq-mck', 'other-eml-alt-mbl-mck', 'other-eml-alt-mgi-mck', 'other-eml-alt-mcq-mck', 'meetpartners-eml-alt-mck-pub-ext-2501----') THEN 'Alerts'
       ELSE 'Other'
     END AS newsletter_name,
     SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS global_reads
   FROM web_hit_data
   WHERE sitecore_evar_id <> ''
     AND LOWER(site_section_2_evar_name) <> 'alumni'
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND last_touch_marketing_channel_name <> ''
     AND device_type <> ''
     AND (post_evar88 IS NULL OR post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'))
     AND last_touch_marketing_channel_name = 'Email'
     AND dt >= '2024-01-01'
   GROUP BY dt, newsletter_name, combined_psid
)
SELECT
  EXTRACT(YEAR FROM CAST(g.dt AS DATE)) AS year,
  EXTRACT(MONTH FROM CAST(g.dt AS DATE)) AS month_number,
  us.job_title_name,
  CASE 
    WHEN g.newsletter_name IS NULL THEN NULL
    WHEN UPPER(g.newsletter_name) LIKE 'N%_%' THEN UPPER(SPLIT_PART(g.newsletter_name, '_', 1))
    ELSE LOWER(g.newsletter_name)
  END AS subscription,
  g.newsletter_name AS newsletter_code,
  SUM(g.global_reads) AS global_reads,
  SUM(i.insight_reads) AS insights_reads
FROM global_reads g
LEFT JOIN insights_reads i 
  ON g.newsletter_name = i.newsletter_name 
  AND g.dt = i.dt 
  AND g.combined_psid = i.combined_psid
INNER JOIN user_subscription us 
  ON g.combined_psid = CAST(us.user_identifier AS VARCHAR)
WHERE g.newsletter_name <> 'Other'
GROUP BY 
  EXTRACT(YEAR FROM CAST(g.dt AS DATE)),
  EXTRACT(MONTH FROM CAST(g.dt AS DATE)),
  us.job_title_name,
  g.newsletter_name
