{{ config(materialized='view') }}

WITH metadata_info AS (
   SELECT
     'Article' AS type,
     sitecore_id
   FROM {{ ref('article_info') }}
   WHERE title_text <> ''
   
   UNION ALL    
   
   SELECT
     (CASE WHEN (SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions')) THEN 'Knowledge Blog' 
           WHEN (SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog') THEN 'NAM Blog' 
           ELSE 'Knowledge Blog' END) AS type,
     sitecore_identifier AS sitecore_id
   FROM {{ ref('sitecore_blog_info') }}
   WHERE blog_title_text <> ''
   
   UNION ALL    
   
   SELECT
     'UB_Page' AS type,
     sitecore_id
   FROM {{ ref('sitecore_ub_info') }}
   WHERE title <> '' 
     AND (content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')
          OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights')
          OR (SPLIT_PART(full_page_url, '/', 6) = 'our-insights' AND SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')))
), app_article_blog_channel_detail AS (
   SELECT
     (CASE WHEN (a.type = 'Article') THEN 'App Article' 
           WHEN (a.type = 'Knowledge Blog') THEN 'App Blog' 
           WHEN (a.type = 'NAM Blog') THEN 'App NAM Blog' 
           WHEN (a.type = 'UB_Page') THEN 'App UB_Page' END) AS source,
     REPLACE(REPLACE(sitecore_prop_id, '{', ''), '}', '') AS sitecore_id,
     SUBSTR(report_suite_time, 1, 10) AS traffic_date,
     c.channel_name AS last_touch_marketing_channel_name,
     visitor_id,
     (CASE WHEN (post_page_event = 0) THEN 1 ELSE 0 END) AS page_view_count
   FROM {{ ref('app_hit_data') }} h
   INNER JOIN metadata_info a ON a.sitecore_id = REPLACE(REPLACE(h.sitecore_prop_id, '{', ''), '}', '')
   LEFT JOIN (
      SELECT DISTINCT
        channel_id,
        channel_name
      FROM {{ ref('marketing_channel_lkp') }}
      WHERE source = 'app'
   ) c ON h.last_touch_channel_id = c.channel_id
   WHERE exclude_hit = 0 
     AND NOT (hit_source IN (5, 7, 8, 9))
     AND sitecore_prop_id <> ''
     AND last_touch_channel_id IS NOT NULL
     AND SUBSTR(report_suite_time, 1, 10) IN (
        SELECT DISTINCT date
        FROM {{ ref('web_load_control_file') }}
     )
) 
SELECT
  source,
  sitecore_id,
  traffic_date,
  last_touch_marketing_channel_name,
  COUNT(DISTINCT visitor_id) AS visitor_count,
  SUM(page_view_count) AS page_view_count
FROM (
   SELECT
     (CASE WHEN (m.type = 'Article') THEN 'Dotcom Article' 
           WHEN (m.type = 'Knowledge Blog') THEN 'Dotcom Blog' 
           WHEN (m.type = 'NAM Blog') THEN 'Dotcom NAM Blog' 
           WHEN (m.type = 'UB_Page') THEN 'Dotcom UB_Page' END) AS source,
     m.sitecore_id AS sitecore_id,
     dt AS traffic_date,
     last_touch_marketing_channel_name,
     visitor_id,
     (CASE WHEN (post_page_event = 0) THEN 1 ELSE 0 END) AS page_view_count
   FROM {{ ref('article_practice_summary') }} a
   INNER JOIN metadata_info m ON m.sitecore_id = REPLACE(REPLACE(a.sitecore_id, '{', ''), '}', '')
   WHERE a.sitecore_id <> ''
     AND LOWER(site_section_2_name) <> 'alumni'
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND (last_touch_marketing_channel_name <> '' OR last_touch_marketing_channel_name IS NOT NULL)
     AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88_ua_text IS NULL)
) 
GROUP BY source, sitecore_id, traffic_date, last_touch_marketing_channel_name

UNION ALL 

SELECT
  source,
  sitecore_id,
  traffic_date,
  last_touch_marketing_channel_name,
  COUNT(DISTINCT visitor_id) AS visitor_count,
  SUM(page_view_count) AS page_view_count
FROM app_article_blog_channel_detail
GROUP BY source, sitecore_id, traffic_date, last_touch_marketing_channel_name

UNION ALL 

SELECT
  source_name AS source,
  REPLACE(REPLACE(h.sitecore_id, '{', ''), '}', '') AS sitecore_id,
  traffic_date,
  TRIM(last_touch_channel_name) AS last_touch_marketing_channel_name,
  visitor_count,
  content_view_count AS article_page_view
FROM {{ ref('daily_article_blog_channel_summary_history') }} h
INNER JOIN metadata_info m ON m.sitecore_id = REPLACE(REPLACE(h.sitecore_id, '{', ''), '}', '')
WHERE traffic_date < '2019-07-01' 
  AND source_name IN ('Dotcom Blog', 'App Blog', 'Dotcom Article', 'App Article')
ORDER BY source ASC, traffic_date DESC, sitecore_id ASC, last_touch_marketing_channel_name ASC
