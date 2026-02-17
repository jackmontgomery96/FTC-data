{{ config(materialized='view') }}

WITH
  metadata_info AS (
    SELECT
      'Article' AS type,
      sitecore_id,
      title_text
    FROM {{ ref('article_info') }}
    WHERE title_text <> ''
    UNION ALL
    SELECT
      CASE
        WHEN SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions') THEN 'Knowledge Blog'
        WHEN SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog' THEN 'NAM Blog'
        ELSE NULL
      END AS type,
      sitecore_identifier AS sitecore_id,
      blog_title_text AS title_text
    FROM {{ ref('sitecore_blog_info') }}
    WHERE blog_title_text <> ''
    UNION ALL
    SELECT
      'UB_Page' AS type,
      sitecore_id,
      TRIM(title) AS title_text
    FROM {{ ref('sitecore_ub_info') }}
    WHERE title <> ''
      AND (
        content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')
        OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights')
        OR (SPLIT_PART(full_page_url, '/', 6) = 'our-insights' AND SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities'))
      )
  ),
  app_hit AS (
    SELECT
      sitecore_evar_id,
      SUM(article_page_view_count) AS app_page_view_count
    FROM {{ ref('app_hit_data_daily_summary') }} a
    INNER JOIN metadata_info m ON a.sitecore_evar_id = m.sitecore_id
    GROUP BY sitecore_evar_id
  ),
  article_blog_summary AS (
    SELECT
      a.sitecore_id,
      SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count
    FROM {{ ref('article_practice_summary') }} a
    INNER JOIN metadata_info m ON a.sitecore_id = m.sitecore_id
    WHERE a.sitecore_id <> ''
      AND exclude_hit = 0
      AND NOT (hit_source IN (5, 7, 8, 9))
      AND LOWER(site_section_2_name) <> 'alumni'
      AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
      AND (
        post_evar88_ua_text NOT IN (
          'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
          'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
          'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
        ) OR post_evar88_ua_text IS NULL
      )
    GROUP BY a.sitecore_id
  ),
  web_app_pv AS (
    SELECT
      ai.sitecore_id,
      ai.title_text,
      COALESCE(b.page_view_count, 0)
        + COALESCE(aa.page_view_count, 0)
        + COALESCE(d.app_page_view_count, 0)
        + COALESCE(aa.app_page_view_count, 0) AS page_view_count
    FROM metadata_info ai
    LEFT JOIN article_blog_summary b ON ai.sitecore_id = b.sitecore_id
    LEFT JOIN app_hit d ON ai.sitecore_id = d.sitecore_evar_id
    LEFT JOIN (
      SELECT *
      FROM {{ ref('article_blog_activity_summary_history') }}
    ) aa ON aa.sitecore_id = ai.sitecore_id
  )
SELECT
  DENSE_RANK() OVER (ORDER BY w.page_view_count DESC) AS Rank,
  w.page_view_count AS lifetime_page_views,
  a.*
FROM web_app_pv w
LEFT JOIN {{ ref('content_daily_summary_parquet_vw') }} a ON w.sitecore_id = a.sitecore_id
