{{ config(materialized='view') }}

WITH
  metadata_info AS (
   SELECT
     'Article' AS type,
     sitecore_id,
     TRIM(title_text) AS title_text,
     content_type,
     article_type,
     source_name,
     practice,
     TRIM(url_text) AS url_text,
     contributory_practice_name,
     standard_practice_name,
     by_author_text,
     best_guess_publication_date AS publication_date,
     randedashboard_name AS must_win_client_themes,
     by_nonpartnerauthors_text AS non_partner_authors
   FROM
     article_info
   WHERE (title_text <> '')
UNION ALL    
   SELECT
     (CASE WHEN (SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions')) THEN 'Knowledge Blog' WHEN (SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog') THEN 'NAM Blog' END) AS type,
     sitecore_identifier AS sitecore_id,
     TRIM(blog_title_text) AS title_text,
     blog_content_type AS content_type,
     'Blog Post' AS article_type,
     NULL AS source_name,
     blog_practice_name AS practice,
     blog_url_text AS url_text,
     NULL AS contributory_practice_name,
     blog_practice_name AS standard_practice_name,
     authors_text AS by_author_text,
     display_date AS publication_date,
     NULL AS must_win_client_themes,
     NULL AS non_partner_authors
   FROM
     sitecore_blog_info
   WHERE (blog_title_text <> '')
UNION ALL    
   SELECT
     'UB_Page' AS type,
     sitecore_id,
     TRIM(title) AS title_text,
     content_type_name AS content_type,
     'UB' AS article_type,
     NULL AS source_name,
     (CASE WHEN (practice = '') THEN REPLACE(site_section3, '-', ' ') ELSE practice END) AS practice,
     full_page_url AS url_text,
     NULL AS contributory_practice_name,
     NULL AS standard_practice_name,
     NULL AS by_author_text,
     best_guess_publication_date AS publication_date,
     NULL AS must_win_client_themes,
     NULL AS non_partner_authors
   FROM
     sitecore_ub_info
   WHERE ((title <> '') AND (((content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')) OR (SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights'))) OR ((SPLIT_PART(full_page_url, '/', 6) = 'our-insights') AND (SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')))))
) 
SELECT
  m.*,
  w.etl_load_date,
  (COALESCE(h.page_view_count, 0) + COALESCE(w.page_view_count, 0)) AS page_view_count,
  (COALESCE(h.app_page_view_count, 0) + COALESCE(a.article_page_view_count, 0)) AS app_article_page_view_count,
  (COALESCE(h.download_count, 0) + COALESCE(w.total_download_count, 0)) AS total_download_count,
  (COALESCE(h.social_share_count, 0) + COALESCE(w.social_shares, 0)) AS social_share_count,
  (COALESCE(h.app_share_count, 0) + COALESCE(a.social_share_count, 0)) AS app_social_shares_count,
  (COALESCE(h.email_count, 0) + COALESCE(w.email_shares, 0)) AS email_start_count,
  COALESCE(w.print_success_count, 0) AS print_success_count,
  (COALESCE(h.app_save_count, 0) + COALESCE(a.save_article_count, 0)) AS app_save_article_count,
  COALESCE(w.save_success_count, 0) AS save_success_count,
  (COALESCE(r.direct_page_view_count, 0) + COALESCE(w.direct_page_view_count, 0)) AS direct_page_view_count,
  (COALESCE(r.refresh_page_view_count, 0) + COALESCE(w.refreshed_page_view_count, 0)) AS refreshed_page_view_count,
  (COALESCE(h.print_count, 0) + COALESCE(w.prints, 0)) AS print_count,
  COALESCE(w.total_time_spent, 0) AS web_total_time_spent,
  COALESCE(w.downloads, 0) AS web_download_attempt_count
FROM
  metadata_info m
LEFT JOIN (
   SELECT *
   FROM
     article_blog_recirculation_summary_history
)  r ON (m.sitecore_id = r.sitecore_id)
LEFT JOIN (
   SELECT *
   FROM
     article_blog_activity_summary_history
)  h ON (m.sitecore_id = h.sitecore_id)
LEFT JOIN (
   SELECT *
   FROM
     web_hit_data_lifetime_summary
   WHERE (etl_load_date = CURRENT_DATE())
)  w ON (m.sitecore_id = w.sitecore_id)
LEFT JOIN (
   SELECT *
   FROM
     app_hit_data_lifetime_summary
   WHERE (etl_load_date = CURRENT_DATE())
)  a ON (m.sitecore_id = a.sitecore_evar_id)
