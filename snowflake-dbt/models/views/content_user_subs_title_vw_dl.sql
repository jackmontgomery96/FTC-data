{{ config(materialized='view') }}

WITH
  visitor_condition AS (
   SELECT DISTINCT visitor_id
   FROM web_hit_data
   WHERE dt >= '2019-07-01' 
     AND exclude_hit = 0 
     AND NOT (hit_source IN (5, 7, 8, 9)) 
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
     AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88 IS NULL) 
     AND LOWER(site_section_2_evar_name) <> 'alumni' 
     AND (psid_evar_id IS NOT NULL OR SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1) <> '')
) 
, meta_data AS (
   SELECT DISTINCT
     sitecore_id,
     title_text
   FROM article_info
   
   UNION ALL    
   
   SELECT DISTINCT
     sitecore_identifier AS sitecore_id,
     blog_title_text AS title_text
   FROM sitecore_blog_info
   
   UNION ALL    
   
   SELECT DISTINCT
     sitecore_id,
     title AS title_text
   FROM sitecore_ub_info
) 
, dotcom AS (
   SELECT DISTINCT
     CAST(psid_evar_id AS VARCHAR) AS user_identifier,
     ai.sitecore_id,
     ai.title_text
   FROM web_hit_data h
   LEFT JOIN meta_data ai ON ai.sitecore_id = h.sitecore_evar_id
   WHERE dt >= '2019-01-01' 
     AND exclude_hit = 0 
     AND NOT (hit_source IN (5, 7, 8, 9)) 
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
     AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88 IS NULL) 
     AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni' 
     AND visitor_id IN (SELECT DISTINCT visitor_id FROM visitor_condition)
   GROUP BY psid_evar_id, ai.sitecore_id, ai.title_text
   
   UNION ALL    
   
   SELECT
     (CASE WHEN (LENGTH(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1)) <= 8) 
           THEN CAST(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1) AS VARCHAR) 
           ELSE '0' END) AS user_identifier,
     ai.sitecore_id,
     ai.title_text
   FROM web_hit_data h
   LEFT JOIN meta_data ai ON ai.sitecore_id = h.sitecore_evar_id
   WHERE dt >= '2019-01-01' 
     AND exclude_hit = 0 
     AND NOT (hit_source IN (5, 7, 8, 9)) 
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
     AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88 IS NULL) 
     AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni' 
     AND visitor_id IN (SELECT DISTINCT visitor_id FROM visitor_condition)
   GROUP BY user_identifier, ai.sitecore_id, ai.title_text
) 
, user_sub AS (
   SELECT
     web.sitecore_id,
     web.title_text,
     (CASE WHEN (job_title_name = 'CEO') THEN 'Chief Executive Officer' 
           WHEN (job_title_name = 'C-level (Other)') THEN 'C-Level Executives (uncategorised)' 
           ELSE job_title_name END) AS job_title,
     COUNT(DISTINCT us.user_identifier) AS contacts
   FROM user_subscription us
   INNER JOIN dotcom web ON CAST(us.user_identifier AS VARCHAR) = CAST(web.user_identifier AS VARCHAR) 
     AND job_title_name IN ('CEO', 'Chief Executive Officer', 'Chief Financial Officer', 'Chief Operating Officer', 'Chief Technology Officer', 'Chief Information Officer', 'Chief Marketing Officer', 'Chief Human Resources Officer', 'Chief Digital Officer', 'Chief Data Officer', 'C-level (Other)')
   GROUP BY web.sitecore_id, web.title_text, job_title_name
) 
SELECT *
FROM user_sub;