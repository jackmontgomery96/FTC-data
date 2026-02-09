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
           WHEN (SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog') THEN 'NAM Blog' 
           END) AS type,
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
     AND (content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page')
          OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights')
          OR (SPLIT_PART(full_page_url, '/', 6) = 'our-insights' AND SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')))
) 
SELECT
  type,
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
  publication_date,
  must_win_client_themes,
  non_partner_authors
FROM metadata_info
