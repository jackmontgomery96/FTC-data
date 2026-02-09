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
     'UB_Page' AS type,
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
, union_of_all AS (
   SELECT
     a.sitecore_id,
     a.dt AS traffic_date,
     b.social_shares AS social_share_count,
     e.social_shares AS app_social_shares_count,
     e.app_save_article_count,
     (COALESCE(b.download_attempt, 0) + COALESCE(b.download_success, 0)) AS total_download_count
   FROM (
      SELECT
        REPLACE(REPLACE(a.sitecore_id, '{', ''), '}', '') AS sitecore_id,
        dt
      FROM article_practice_summary a
      WHERE a.sitecore_id <> ''
        AND LOWER(site_section_2_name) <> 'alumni'
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
        AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88_ua_text IS NULL)
        AND dt >= '2023-01-01'
      GROUP BY REPLACE(REPLACE(a.sitecore_id, '{', ''), '}', ''), dt
      
      UNION       
      
      SELECT
        REPLACE(REPLACE(sitecore_prop_id, '{', ''), '}', '') AS sitecore_id,
        SUBSTRING(report_suite_time, 1, 10) AS dt
      FROM app_hit_data a
      WHERE sitecore_prop_id <> ''
        AND exclude_hit = 0
        AND NOT (hit_source IN (5, 7, 8, 9))
        AND SUBSTRING(report_suite_time, 1, 10) >= '2023-01-01'
        AND SUBSTRING(report_suite_time, 1, 10) <= (SELECT MAX(date) FROM web_load_control_file)
      GROUP BY REPLACE(REPLACE(sitecore_prop_id, '{', ''), '}', ''), SUBSTRING(report_suite_time, 1, 10)
   ) a
   LEFT JOIN (
      SELECT
        dt,
        REPLACE(REPLACE(a.sitecore_id, '{', ''), '}', '') AS sitecore_id,
        SUM(social_media_shares_event_indicator) AS Social_Shares,
        (CASE WHEN (dt <= '2021-02-28') THEN SUM(download_event_indicator) ELSE 0 END) AS download_attempt,
        (CASE WHEN (dt >= '2021-03-01') THEN SUM(download_success_event_indicator) ELSE 0 END) AS download_success
      FROM article_practice_summary a
      WHERE a.sitecore_id <> ''
        AND LOWER(site_section_2_name) <> 'alumni'
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
        AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88_ua_text IS NULL)
        AND dt >= '2023-01-01'
      GROUP BY dt, REPLACE(REPLACE(a.sitecore_id, '{', ''), '}', '')
   ) b ON a.dt = b.dt AND a.sitecore_id = b.sitecore_id
   LEFT JOIN (
      SELECT
        SUBSTRING(report_suite_time, 1, 10) AS dt,
        REPLACE(REPLACE(sitecore_evar_id, '{', ''), '}', '') AS sitecore_evar_id,
        SUM(share_article_event_indicator) AS social_shares,
        SUM(save_article_event_indicator) AS app_save_article_count
      FROM app_hit_data
      WHERE sitecore_evar_id <> ''
        AND exclude_hit = 0
        AND NOT (hit_source IN (5, 7, 8, 9))
        AND SUBSTRING(report_suite_time, 1, 10) >= '2023-01-01'
        AND SUBSTRING(report_suite_time, 1, 10) <= (SELECT MAX(date) FROM web_load_control_file)
      GROUP BY SUBSTRING(report_suite_time, 1, 10), REPLACE(REPLACE(sitecore_evar_id, '{', ''), '}', '')
   ) e ON a.dt = e.dt AND a.sitecore_id = e.sitecore_evar_id
) 
SELECT
  ai.sitecore_id,
  traffic_date,
  ai.content_type,
  ai.article_type,
  ai.title_text,
  ai.by_author_text,
  ai.standard_practice_name,
  ai.source_name,
  ai.url_text,
  ai.publication_date,
  ai.must_win_client_themes,
  ai.non_partner_authors,
  social_share_count,
  app_social_shares_count,
  app_save_article_count,
  total_download_count
FROM union_of_all uoa
INNER JOIN metadata_info ai ON uoa.sitecore_id = ai.sitecore_id
