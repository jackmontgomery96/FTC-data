{{ config(materialized='view') }}

WITH
  metadata_info AS (
    SELECT
      'App Article' AS source_name,
      sitecore_id
    FROM article_info
    WHERE title_text <> ''
    UNION ALL
    SELECT
      CASE 
        WHEN SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions') THEN 'App Blog'
        WHEN SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog' THEN 'App NAM Blog'
        ELSE 'App Blog'
      END AS source_name,
      sitecore_identifier AS sitecore_id
    FROM sitecore_blog_info
    WHERE blog_title_text <> ''
    UNION ALL
    SELECT
      'App UB_Page' AS source_name,
      sitecore_id
    FROM sitecore_ub_info
    WHERE title <> ''
      AND (
        content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page')
        OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights')
        OR (
          SPLIT_PART(full_page_url, '/', 6) = 'our-insights'
          AND SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')
        )
      )
  ),
  app_device_visitor_detail AS (
    SELECT
      m.source_name,
      REPLACE(REPLACE(h.sitecore_evar_id, '{', ''), '}', '') AS sitecore_id,
      device_type,
      COUNT(DISTINCT visitor_id) AS visitor_count,
      SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count,
      SUM(CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END) AS article_page_view
    FROM app_hit_data h
    INNER JOIN metadata_info m ON REPLACE(REPLACE(h.sitecore_evar_id, '{', ''), '}', '') = m.sitecore_id
    WHERE h.sitecore_evar_id <> ''
      AND h.exclude_hit = 0
      AND h.hit_source NOT IN (5, 7, 8, 9)
      AND h.device_type <> ''
    GROUP BY m.source_name, REPLACE(REPLACE(h.sitecore_evar_id, '{', ''), '}', ''), device_type

    UNION ALL

    SELECT
      a.source_name,
      a.sitecore_id,
      CASE WHEN device_type = 'Set-top Box' THEN 'Set Top Box' ELSE device_type END AS device_type,
      SUM(a.visitor_count) AS visitor_count,
      SUM(a.page_view_count) AS page_view_count,
      SUM(a.content_view_count) AS article_page_view
    FROM daily_article_blog_device_summary_history a
    INNER JOIN metadata_info m ON m.sitecore_id = a.sitecore_id
    WHERE a.sitecore_id <> ''
      AND traffic_date < '2019-07-01'
      AND a.source_name IN ('App Article', 'App Blog')
    GROUP BY a.source_name, a.sitecore_id, CASE WHEN device_type = 'Set-top Box' THEN 'Set Top Box' ELSE device_type END
  )
SELECT
  source_name,
  sitecore_id,
  device_type,
  SUM(visitor_count) AS unique_visitor_count,
  SUM(article_page_view) AS page_view_count
FROM app_device_visitor_detail
GROUP BY source_name, sitecore_id, device_type;