{{ config(materialized='view') }}

WITH
  metadata_info AS (
   SELECT sitecore_identifier AS sitecore_id
   FROM {{ ref('sitecore_blog_info') }}
   WHERE blog_title_text <> ''
   
   UNION ALL 
   
   SELECT sitecore_id
   FROM {{ ref('article_info') }}
   WHERE title_text <> ''
   
   UNION ALL 
   
   SELECT sitecore_id
   FROM {{ ref('sitecore_ub_info') }}
   WHERE title <> '' 
     AND (content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')
          OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights')
          OR (SPLIT_PART(full_page_url, '/', 6) = 'our-insights' AND SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')))
) 
, web_detail AS (
   SELECT
     ap.sitecore_evar_id AS sitecore_id,
     SUM((CASE WHEN (post_page_event = 0) THEN 1 ELSE 0 END)) AS web_page_view_count
   FROM {{ ref('web_hit_data') }} ap
   INNER JOIN metadata_info ai ON ap.sitecore_evar_id = ai.sitecore_id
   WHERE ap.sitecore_evar_id <> ''
     AND LOWER(site_section_2_evar_name) <> 'alumni' 
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
     AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88 IS NULL)
   GROUP BY ap.sitecore_evar_id
) 
, app_detail AS (
   SELECT
     sitecore_evar_id AS sitecore_id,
     SUM(article_page_view_count) AS app_page_view_count
   FROM {{ ref('app_hit_data_daily_summary') }} ah
   INNER JOIN metadata_info ai ON ah.sitecore_evar_id = ai.sitecore_id
   GROUP BY sitecore_evar_id
) 
SELECT
  DENSE_RANK() OVER (ORDER BY a.page_view_count DESC) AS Rank,
  a.page_view_count AS lifetime_page_views,
  b.*
FROM (
   SELECT
     w.sitecore_id,
     (COALESCE(web_page_view_count, 0) + COALESCE(a.app_page_view_count, 0)) AS page_view_count
   FROM web_detail w
   LEFT JOIN app_detail a ON w.sitecore_id = a.sitecore_id
   LEFT JOIN (
      SELECT
        h.sitecore_id,
        page_view_count,
        APP_PAGE_VIEW_COUNT
      FROM {{ ref('article_blog_activity_summary_history') }} h
      INNER JOIN metadata_info m ON h.sitecore_id = m.sitecore_id
   ) h ON h.sitecore_id = w.sitecore_id
) a
LEFT JOIN {{ ref('content_activity_summary_union_vw_dl') }} b ON a.sitecore_id = b.sitecore_id
