{{ config(materialized='view') }}

WITH
  metadata_info AS (
   SELECT
     'Article' AS source_name,
     sitecore_id
   FROM
     article_info
   WHERE title_text <> ''
UNION ALL    
   SELECT
     CASE 
       WHEN SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions') THEN 'Blog' 
       WHEN SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog' THEN 'NAM Blog' 
       ELSE 'Blog' 
     END AS source_name,
     sitecore_identifier AS sitecore_id
   FROM
     sitecore_blog_info
   WHERE blog_title_text <> ''
UNION ALL    
   SELECT
     'UB_Page' AS source_name,
     sitecore_id
   FROM
     sitecore_ub_info
   WHERE title <> '' 
     AND (content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')
          OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights')
          OR (SPLIT_PART(full_page_url, '/', 6) = 'our-insights' AND SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')))
) 
, web_channel_visitor_detail AS (
   SELECT *
   FROM (
      SELECT
        CASE 
          WHEN m.source_name = 'Blog' THEN 'Dotcom Blog' 
          WHEN m.source_name = 'Article' THEN 'Dotcom Article' 
          WHEN m.source_name = 'NAM Blog' THEN 'Dotcom NAM Blog' 
          WHEN m.source_name = 'UB_Page' THEN 'Dotcom UB_Page' 
        END AS source_name,
        REPLACE(REPLACE(a.sitecore_id, '{'), '}') AS sitecore_id,
        TRIM(last_touch_marketing_channel_name) AS last_touch_marketing_channel_name,
        COUNT(DISTINCT visitor_id) AS visitor_count,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count
      FROM
        article_practice_summary a
      INNER JOIN metadata_info m ON REPLACE(REPLACE(a.sitecore_id, '{'), '}') = m.sitecore_id
      WHERE a.sitecore_id <> ''
        AND LOWER(site_section_2_name) <> 'alumni'
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
        AND last_touch_marketing_channel_name <> ''
        AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88_ua_text IS NULL)
      GROUP BY source_name, REPLACE(REPLACE(a.sitecore_id, '{'), '}'), last_touch_marketing_channel_name
UNION ALL       
      SELECT
        source_name,
        sitecore_id,
        last_touch_marketing_channel_name,
        visitor_count,
        page_view_count
      FROM (
         SELECT
           a.source_name,
           a.sitecore_id,
           TRIM(last_touch_channel_name) AS last_touch_marketing_channel_name,
           SUM(visitor_count) AS visitor_count,
           SUM(page_view_count) AS page_view_count
         FROM
           daily_article_blog_channel_summary_history a
         INNER JOIN metadata_info m ON a.sitecore_id = m.sitecore_id
         WHERE a.source_name IN ('Dotcom Article', 'Dotcom Blog')
           AND a.sitecore_id <> ''
           AND traffic_date < '2019-07-01'
         GROUP BY a.source_name, a.sitecore_id, last_touch_channel_name
      )
   ) a
) 
, app_channel_visitor_detail AS (
   SELECT *
   FROM (
      SELECT
        CASE 
          WHEN m.source_name = 'Blog' THEN 'App Blog' 
          WHEN m.source_name = 'Article' THEN 'App Article' 
          WHEN m.source_name = 'NAM Blog' THEN 'App NAM Blog' 
          WHEN m.source_name = 'UB_Page' THEN 'App UB_Page' 
        END AS source_name,
        REPLACE(REPLACE(sitecore_prop_id, '{'), '}') AS sitecore_id,
        TRIM(c.channel_name) AS last_touch_marketing_channel_name,
        COUNT(DISTINCT visitor_id) AS visitor_count,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count,
        SUM(CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END) AS article_page_view
      FROM
        app_hit_data h
      INNER JOIN metadata_info m ON REPLACE(REPLACE(h.sitecore_prop_id, '{'), '}') = m.sitecore_id
      LEFT JOIN (
         SELECT DISTINCT
           channel_id,
           channel_name
         FROM
           marketing_channel_lkp
         WHERE source = 'app'
      ) c ON h.last_touch_channel_id = c.channel_id
      WHERE exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND sitecore_prop_id <> ''
        AND last_touch_channel_id IS NOT NULL
      GROUP BY source_name, REPLACE(REPLACE(sitecore_prop_id, '{'), '}'), TRIM(c.channel_name)
UNION ALL       
      SELECT
        source_name,
        sitecore_id,
        last_touch_marketing_channel_name,
        visitor_count,
        page_view_count,
        article_page_view
      FROM (
         SELECT
           v.source_name,
           REPLACE(REPLACE(v.sitecore_id, '{'), '}') AS sitecore_id,
           TRIM(last_touch_channel_name) AS last_touch_marketing_channel_name,
           SUM(visitor_count) AS visitor_count,
           SUM(page_view_count) AS page_view_count,
           SUM(content_view_count) AS article_page_view
         FROM
           daily_article_blog_channel_summary_history v
         INNER JOIN metadata_info m ON REPLACE(REPLACE(v.sitecore_id, '{'), '}') = m.sitecore_id
         WHERE v.source_name IN ('App Article', 'App Blog')
           AND v.sitecore_id <> ''
           AND traffic_date < '2019-07-01'
         GROUP BY v.source_name, v.sitecore_id, last_touch_channel_name
      )
   ) a
) 
SELECT
  source_name,
  sitecore_id,
  last_touch_marketing_channel_name,
  SUM(visitor_count) AS visitor_count,
  SUM(page_view_count) AS page_view
FROM
  web_channel_visitor_detail
GROUP BY source_name, sitecore_id, last_touch_marketing_channel_name
UNION ALL 
SELECT
  source_name,
  sitecore_id,
  last_touch_marketing_channel_name,
  SUM(visitor_count) AS visitor_count,
  SUM(article_page_view) AS page_view
FROM
  app_channel_visitor_detail
GROUP BY source_name, sitecore_id, last_touch_marketing_channel_name
