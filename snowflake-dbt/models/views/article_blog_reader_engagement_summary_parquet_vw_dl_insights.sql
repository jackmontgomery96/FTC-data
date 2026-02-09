{{ config(materialized='view') }}

WITH
  metadata_info AS (
   SELECT
     'Article' AS type,
     sitecore_id,
     title_text,
     content_type,
     article_type,
     source_name,
     practice,
     url_text,
     contributory_practice_name,
     standard_practice_name,
     by_author_text,
     best_guess_publication_date AS publication_date
   FROM article_info
   WHERE title_text <> ''
   UNION ALL
   SELECT
     CASE 
       WHEN split_part(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions') THEN 'Knowledge Blog'
       WHEN split_part(blog_url_text, '/', 5) = 'new-at-mckinsey-blog' THEN 'NAM Blog'
     END AS type,
     sitecore_identifier AS sitecore_id,
     blog_title_text AS title_text,
     blog_content_type AS content_type,
     'Blog Post' AS article_type,
     NULL AS source_name,
     blog_practice_name AS practice,
     blog_url_text AS url_text,
     NULL AS contributory_practice_name,
     blog_practice_name AS standard_practice_name,
     authors_text AS by_author_text,
     display_date AS publication_date
   FROM sitecore_blog_info
   WHERE blog_title_text <> ''
   UNION ALL
   SELECT
     'UB_Page' AS type,
     sitecore_id,
     title AS title_text,
     content_type_name AS content_type,
     'UB' AS article_type,
     NULL AS source_name,
     CASE WHEN practice = '' THEN replace(site_section3, '-', ' ') ELSE practice END AS practice,
     full_page_url AS url_text,
     NULL AS contributory_practice_name,
     NULL AS standard_practice_name,
     NULL AS by_author_text,
     best_guess_publication_date AS publication_date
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
, lifetime_data AS (
   SELECT *
   FROM web_app_visitors_lifetime_summary
   WHERE etl_load_date = current_date()
) 
SELECT
  m.*,
  (COALESCE(h.dotcom_visitor_count, 0) + COALESCE(w.visitor_count, 0)) AS visitor_count,
  (COALESCE(h.app_visitor_count, 0) + COALESCE(a.visitor_count, 0)) AS app_visitor_count,
  (COALESCE(w.scroll_30_percent_visitor_count, 0) + COALESCE(b.visitor_count, 0)) AS scroll_30_percent_visitor_count
FROM metadata_info m
LEFT JOIN article_blog_history_summary h ON m.sitecore_id = h.sitecore_id
LEFT JOIN (
   SELECT *
   FROM article_blog_engagement_summary_history
   WHERE source_name IN ('Dotcom Article', 'Dotcom Blog')
) b ON b.sitecore_id = m.sitecore_id
LEFT JOIN (
   SELECT *
   FROM lifetime_data
   WHERE source_name = 'Web'
) w ON m.sitecore_id = w.sitecore_id
LEFT JOIN (
   SELECT *
   FROM lifetime_data
   WHERE source_name = 'App'
) a ON m.sitecore_id = a.sitecore_id
