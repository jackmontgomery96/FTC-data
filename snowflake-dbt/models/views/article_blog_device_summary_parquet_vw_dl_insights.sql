{{ config(materialized='view') }}

WITH
  metadata_info AS (
   SELECT
     'Dotcom Article' AS source_name,
     sitecore_id
   FROM article_info
   WHERE title_text <> ''
   UNION ALL
   SELECT
     CASE 
       WHEN split_part(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions') THEN 'Dotcom Blog'
       WHEN split_part(blog_url_text, '/', 5) = 'new-at-mckinsey-blog' THEN 'Dotcom NAM Blog'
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
     AND (
       content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')
       OR split_part(full_page_url, '/', 4) IN ('featured-insights')
       OR (
         split_part(full_page_url, '/', 6) = 'our-insights'
         AND split_part(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')
       )
     )
) 
, web_device_visitor_detail AS (
   SELECT
     m.source_name,
     replace(replace(a.sitecore_id, '{', ''), '}', '') AS sitecore_id,
     device_type,
     count(DISTINCT visitor_id) AS visitor_count,
     sum(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count
   FROM article_practice_summary a
   INNER JOIN metadata_info m ON replace(replace(a.sitecore_id, '{', ''), '}', '') = m.sitecore_id
   WHERE a.sitecore_id <> ''
     AND lower(site_section_2_name) <> 'alumni'
     AND a.sitecore_id NOT LIKE '#%'
     AND a.sitecore_id NOT LIKE '$%'
     AND a.sitecore_id NOT LIKE '''-%'
     AND a.sitecore_id NOT LIKE '/*%'
     AND a.sitecore_id NOT LIKE '<%'
     AND lower(user_server) IN (
       'www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org'
     )
     AND last_touch_marketing_channel_name <> ''
     AND device_type <> ''
     AND (
       NOT post_evar88_ua_text IN (
         'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp',
         'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
         'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
         'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
         'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
         'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
         'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
         'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
         'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
         'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
       )
       OR post_evar88_ua_text IS NULL
     )
   GROUP BY m.source_name, replace(replace(a.sitecore_id, '{', ''), '}', ''), device_type
   UNION ALL
   SELECT
     source_name,
     sitecore_id,
     device_type,
     sum(visitor_count) AS visitor_count,
     sum(page_view_count) AS page_view_count
   FROM (
     SELECT
       a.source_name,
       a.sitecore_id,
       CASE 
         WHEN device_type = 'Other' THEN 'Desktop'
         WHEN device_type = 'Television' THEN 'TV'
         WHEN device_type = 'Gaming Console' THEN 'Games Console'
         WHEN device_type = 'Set-top Box' THEN 'Set Top Box'
         WHEN device_type = 'EReader' THEN 'eReader'
         ELSE device_type
       END AS device_type,
       visitor_count,
       page_view_count
     FROM daily_article_blog_device_summary_history a
     INNER JOIN metadata_info m ON a.sitecore_id = m.sitecore_id
     WHERE a.source_name IN ('Dotcom Blog', 'Dotcom Article')
       AND a.sitecore_id <> ''
       AND traffic_date < '2019-07-01'
   )
   GROUP BY source_name, sitecore_id, device_type
) 
SELECT
  source_name,
  sitecore_id,
  device_type,
  sum(visitor_count) AS unique_visitor_count,
  sum(page_view_count) AS page_view_count
FROM web_device_visitor_detail
GROUP BY source_name, sitecore_id, device_type
UNION ALL
SELECT * FROM app_article_blog_device_summary_parquet_vw
ORDER BY source_name ASC, sitecore_id ASC, device_type ASC
