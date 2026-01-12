{{ config(materialized='view') }}

WITH
  metadata_info AS (
   SELECT
     'Article' AS type,
     sitecore_id,
     title_text,
     url_text,
     content_type,
     article_type,
     source_name,
     practice,
     contributory_practice_name,
     standard_practice_name,
     abbreviate_standard_practice_name,
     by_author_text,
     best_guess_publication_date AS publication_date,
     randedashboard_name AS must_win_client_themes,
     by_nonpartnerauthors_text AS non_partner_authors
   FROM article_info
   WHERE title_text <> ''
   
   UNION ALL    
   
   SELECT
     (CASE WHEN (SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions')) THEN 'Blog' 
           WHEN (SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog') THEN 'NAM Blog' END) AS type,
     sitecore_identifier AS sitecore_id,
     blog_title_text AS title_text,
     blog_url_text AS url_text,
     blog_content_type AS content_type,
     'Blog Post' AS article_type,
     NULL AS source_name,
     blog_practice_name AS practice,
     NULL AS contributory_practice_name,
     blog_practice_name AS standard_practice_name,
     blog_practice_name AS abbreviate_standard_practice_name,
     authors_text AS by_author_text,
     display_date AS publication_date,
     NULL AS must_win_client_themes,
     NULL AS non_partner_authors
   FROM sitecore_blog_info
   WHERE blog_title_text <> ''
   
   UNION ALL    
   
   SELECT
     'UB Page' AS type,
     sitecore_id,
     TRIM(title) AS title_text,
     full_page_url AS url_text,
     content_type_name AS content_type,
     'UB' AS article_type,
     NULL AS source_name,
     (CASE WHEN (practice = '') THEN REPLACE(site_section3, '-', ' ') ELSE practice END) AS practice,
     NULL AS contributory_practice_name,
     NULL AS standard_practice_name,
     (CASE WHEN (practice = '') THEN REPLACE(site_section3, '-', ' ') ELSE practice END) AS abbreviate_standard_practice_name,
     NULL AS by_author_text,
     best_guess_publication_date AS publication_date,
     NULL AS must_win_client_themes,
     NULL AS non_partner_authors
   FROM sitecore_ub_info
   WHERE title <> '' 
     AND (content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')
          OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights')
          OR (SPLIT_PART(full_page_url, '/', 6) = 'our-insights' AND SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')))
) 
, web_detail AS (
   SELECT
     dt AS traffic_date,
     REPLACE(REPLACE(ap.sitecore_id, '{'), '}') AS sitecore_id,
     visitor_id,
     social_media_shares_event_indicator,
     page_type_name,
     site_section_2_name,
     (CASE WHEN (LOWER(SPLIT_PART(scroll_milestone_ippv_page_scroll_dwell_rate_time, '|', 4)) = 'true') THEN 1 ELSE 0 END) AS scroll_30_percent_indicator,
     (CASE WHEN (LOWER(SPLIT_PART(scroll_milestone_ippv_page_scroll_dwell_rate_time, '|', 4)) = 'true') THEN visitor_id ELSE NULL END) AS scroll_30_percent_visitor_id,
     (CASE WHEN (post_page_event = 0) THEN 1 ELSE 0 END) AS page_view_count
   FROM article_practice_summary ap
   WHERE ap.sitecore_id <> '' 
     AND LOWER(site_section_2_name) <> 'alumni' 
     AND exclude_hit = 0 
     AND NOT (hit_source IN (5, 7, 8, 9)) 
     AND dt >= '2023-01-01' 
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
     AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
          OR post_evar88_ua_text IS NULL)
) 
, app_detail AS (
   SELECT
     dt AS traffic_date,
     REPLACE(REPLACE(sitecore_evar_id, '{'), '}') AS sitecore_id,
     NULL AS visitor_id,
     0 AS scroll_30_percent_indicator,
     0 AS page_view_count
   FROM app_hit_data_daily_summary ah
   WHERE sitecore_evar_id <> '' 
     AND dt >= '2023-01-01' 
     AND dt <= (SELECT MAX(date) FROM web_load_control_file)
) 
, web_app_union AS (
   SELECT *
   FROM (
      SELECT
        w.traffic_date,
        w.sitecore_id,
        w.visitor_id,
        w.scroll_30_percent_indicator,
        w.scroll_30_percent_visitor_id,
        w.page_view_count
      FROM web_detail w
      
      UNION ALL       
      
      SELECT
        a.traffic_date,
        a.sitecore_id,
        a.visitor_id,
        a.scroll_30_percent_indicator,
        NULL AS scroll_30_percent_visitor_id,
        a.page_view_count
      FROM app_detail a
   ) 
) 
SELECT
  ai.type AS source_name,
  wau.traffic_date,
  wau.sitecore_id,
  ai.content_type,
  ai.article_type,
  ai.title_text,
  ai.by_author_text,
  ai.standard_practice_name,
  ai.source_name AS sitecore_source_name,
  ai.url_text,
  ai.publication_date,
  ai.must_win_client_themes,
  ai.non_partner_authors,
  wau.visitor_id,
  wau.scroll_30_percent_indicator,
  wau.scroll_30_percent_visitor_id,
  ai.abbreviate_standard_practice_name,
  wau.page_view_count
FROM web_app_union wau
INNER JOIN metadata_info ai ON wau.sitecore_id = ai.sitecore_id;