{{ config(materialized='view') }}

WITH
  podcast_hit_data AS (
   SELECT
     'Article' AS source_name,
     REPLACE(REPLACE(sitecore_prop_id, '{'), '}') AS sitecore_id,
     event_label_prop_text AS event_label_text,
     dt AS traffic_date,
     (CASE WHEN (LOWER(event_action_prop_name) = 'started') THEN 1 ELSE 0 END) AS podcast_start_indicator,
     (CASE WHEN (LOWER(event_action_prop_name) = 'completed') THEN 1 ELSE 0 END) AS podcast_complete_indicator
   FROM web_hit_data w
   INNER JOIN article_info ai ON (REPLACE(REPLACE(sitecore_prop_id, '{'), '}') = ai.sitecore_id)
   WHERE dt <= '2021-02-08' 
     AND LOWER(event_category_prop_name) = 'podcasts' 
     AND LOWER(site_section_2_evar_name) <> 'alumni' 
     AND currency_type_code = 'USD' 
     AND exclude_hit = 0 
     AND NOT (hit_source IN (5, 7, 8, 9)) 
     AND sitecore_prop_id <> '' 
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
     AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88 IS NULL)
   
   UNION ALL 
   
   SELECT
     'Article' AS source_name,
     REPLACE(REPLACE(sitecore_evar_id, '{'), '}') AS sitecore_id,
     ai.title_text AS event_level_text,
     dt AS traffic_date,
     (CASE WHEN (on_site_audio_play_event_indicator = 1) THEN 1 ELSE null END) AS podcast_start_indicator,
     (CASE WHEN (on_site_audio_75percent_event_indicator = 1) THEN 1 ELSE null END) AS podcast_complete_indicator
   FROM web_hit_data w
   INNER JOIN article_info ai ON (REPLACE(REPLACE(sitecore_evar_id, '{'), '}') = ai.sitecore_id)
   WHERE dt >= '2021-02-09' 
     AND LOWER(ai.article_type) = 'podcast' 
     AND LOWER(site_section_2_evar_name) <> 'alumni' 
     AND exclude_hit = 0 
     AND NOT (hit_source IN (5, 7, 8, 9)) 
     AND sitecore_evar_id <> '' 
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
     AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88 IS NULL)
) 
SELECT
  source_name,
  sitecore_id,
  event_label_text,
  SUM(podcast_start_indicator) AS podcast_start_count,
  SUM(podcast_complete_indicator) AS podcast_complete_count
FROM podcast_hit_data
GROUP BY source_name, sitecore_id, event_label_text
