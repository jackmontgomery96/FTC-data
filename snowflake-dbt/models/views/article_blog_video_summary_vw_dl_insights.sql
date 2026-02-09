{{ config(materialized='view') }}

WITH
  metadata_info AS (
   SELECT
     'Article' AS type,
     sitecore_id
   FROM
     article_info
   WHERE (title_text <> '')
UNION ALL    
   SELECT
     (CASE WHEN (SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions')) THEN 'Blog' WHEN (SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog') THEN 'NAM Blog' ELSE 'Blog' END) AS type,
     sitecore_identifier AS sitecore_id
   FROM
     sitecore_blog_info
   WHERE (blog_title_text <> '')
UNION ALL    
   SELECT
     'UB_Page' AS type,
     sitecore_id
   FROM
     sitecore_ub_info
   WHERE ((title <> '') AND (((content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')) OR (SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights'))) OR ((SPLIT_PART(full_page_url, '/', 6) = 'our-insights') AND (SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')))))
) 
, article_video_detail AS (
   SELECT
     mi.type AS source_name,
     dt AS traffic_date,
     REPLACE(REPLACE(a.sitecore_id, '{'), '}') AS sitecore_id,
     REGEXP_REPLACE(video_evar_name, '[^a-zA-Z0-9`~!@#$%^&*()_+-=|\\}{:";'',./<>? ]', '') AS video_evar_name,
     CAST(video_start AS BIGINT) AS video_start,
     CAST(video_75percent_event_indicator AS BIGINT) AS video_75percent_event_indicator,
     visitor_id,
     page_type_name,
     a.site_section_2_name,
     (CASE WHEN (video_start = 1) THEN visitor_id ELSE NULL END) AS video_start_visitor_id,
     (CASE WHEN (video_75percent_event_indicator = 1) THEN visitor_id ELSE NULL END) AS video_complete_visitor_id,
     currency_type_code
   FROM
     article_practice_summary a
   INNER JOIN metadata_info mi ON (a.sitecore_id = REPLACE(REPLACE(mi.sitecore_id, '{'), '}'))
   WHERE ((((((LOWER(site_section_2_name) <> 'alumni') AND (video_evar_name <> '')) AND (NOT (video_evar_name LIKE '%ceros%'))) AND (NOT (video_evar_name LIKE 'podcast|%'))) AND (NOT (video_evar_name LIKE 'podcast-transcript|%'))) AND (((dt >= '2020-06-09') AND (LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org'))) OR (dt < '2020-06-09'))) AND ((NOT (post_evar88_ua_text IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'))) OR (post_evar88_ua_text IS NULL))
) 
SELECT
  source_name,
  sitecore_id,
  video_evar_name,
  SUM(video_start_count) AS video_start_count,
  SUM(video_complete_count) AS video_complete_count
FROM
  (
   SELECT
     a.source_name,
     a.sitecore_id,
     video_evar_name,
     SUM(video_start) AS video_start_count,
     SUM(video_75percent_event_indicator) AS video_complete_count
   FROM
     article_video_detail a
   WHERE (currency_type_code = 'USD')
   GROUP BY a.source_name, a.sitecore_id, video_evar_name
   HAVING (SUM(video_start) > 0)
UNION ALL    
   SELECT
     source_name,
     sitecore_id AS sitecore_id,
     REGEXP_REPLACE(video_name, '[^a-zA-Z0-9`~!@#$%^&*()_+-=|\\}{:";'',./<>? ]', '') AS video_evar_name,
     video_start_count,
     video_75_complete_count AS video_complete_count
   FROM
     article_blog_video_summary_history
   WHERE ((((NOT (video_name LIKE '%ceros%')) AND (NOT (video_name LIKE 'podcast|%'))) AND (NOT (video_name LIKE 'podcast-transcript|%'))) AND (video_start_count > 0))
)  a
GROUP BY source_name, sitecore_id, video_evar_name
