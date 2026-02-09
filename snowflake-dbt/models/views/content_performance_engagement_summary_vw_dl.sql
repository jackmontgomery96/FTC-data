{{ config(materialized='view') }}

WITH
  metadata_info AS (
   SELECT
     'Article' AS type,
     sitecore_id
   FROM article_info
   WHERE title_text <> ''
   
   UNION ALL    
   
   SELECT
     (CASE WHEN (SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions')) THEN 'Blog' 
           WHEN (SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog') THEN 'NAM Blog' 
           END) AS type,
     sitecore_identifier AS sitecore_id
   FROM sitecore_blog_info
   WHERE blog_title_text <> ''
   
   UNION ALL    
   
   SELECT
     'UB_Page' AS type,
     sitecore_id
   FROM sitecore_ub_info
   WHERE title <> '' 
     AND (content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')
          OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights')
          OR (SPLIT_PART(full_page_url, '/', 6) = 'our-insights' AND SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')))
) 
SELECT
  type AS source_name,
  a.traffic_date,
  a.SITECORE_ID,
  COUNT(DISTINCT a.visitor_id) AS scroll_visitor_count,
  SUM(page_time) AS scroll_total_time_spent,
  (SUM(page_time) / COUNT(DISTINCT a.visitor_id)) AS scroll_average_time_spent
FROM (
   SELECT DISTINCT
     type,
     dt AS traffic_date,
     REPLACE(REPLACE(a.SITECORE_ID, '{'), '}') AS SITECORE_ID,
     visitor_id,
     PAGETIME AS page_time
   FROM article_practice_summary a
   INNER JOIN metadata_info ai ON a.sitecore_id = ai.sitecore_id
   WHERE LOWER(site_section_2_name) <> 'alumni'
     AND a.SITECORE_ID <> ''
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88_ua_text IS NULL)
     AND dt >= '2023-01-01'
) a
INNER JOIN (
   SELECT DISTINCT
     REPLACE(REPLACE(a.SITECORE_ID, '{'), '}') AS SITECORE_ID,
     visitor_id,
     dt AS traffic_date
   FROM article_practice_summary a
   INNER JOIN metadata_info ai ON a.sitecore_id = ai.sitecore_id
   WHERE LOWER(site_section_2_name) <> 'alumni'
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND SPLIT_PART(scroll_milestone_ippv_page_scroll_dwell_rate_time, '|', 4) = 'true'
     AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88_ua_text IS NULL)
     AND dt >= '2023-01-01'
) v ON a.visitor_id = v.visitor_id 
  AND a.traffic_date = v.traffic_date 
  AND a.SITECORE_ID = v.SITECORE_ID
GROUP BY type, a.traffic_date, a.SITECORE_ID
