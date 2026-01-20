{{ config(materialized='view') }}

WITH web_data AS (
    SELECT
      'WEB' AS source_name,
      LEFT(report_suite_time, 7) AS Month_date,
      CASE WHEN DAY(CAST(dt AS DATE)) <= 15 THEN '1' ELSE '2' END AS half_month_number,
      last_touch_marketing_channel_name,
      COUNT(DISTINCT visitor_id) AS web_reader_count,
      SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS web_read_count
    FROM web_hit_data
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
      AND (LOWER(TRIM(campaign_id_evar_text)) <> 'app')
      AND (LOWER(TRIM(article_source_evar_name)) <> 'mgi in the news')
      AND (
        LOWER(TRIM(page_type_evar_name)) IN ('article', 'article - about us', 'mq page', 'mgi page')
        OR LOWER(TRIM(site_section_2_evar_name)) = 'featured-insights'
        OR (
          LOWER(TRIM(site_section_4_evar_name)) = 'our-insights'
          AND LOWER(TRIM(site_section_2_evar_name)) IN ('industries', 'business-functions', 'capabilities')
        )
      )
      AND (
        post_evar88 IS NULL
        OR NOT post_evar88 IN (
          'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp',
          'amazon-kendra', 'amazon-QBusiness',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
          'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
          'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
        )
      )
      AND site_section_5_evar_name <> 'dGhlLXNlbW'
      AND browser_id NOT IN (4013648986, 4201132029, 1132913199, 1810262866)
    GROUP BY
      LEFT(report_suite_time, 7),
      CASE WHEN DAY(CAST(dt AS DATE)) <= 15 THEN '1' ELSE '2' END,
      last_touch_marketing_channel_name
  ),
  app_data AS (
    SELECT
      'APP' AS source_name,
      LEFT(report_suite_time, 7) AS Month_date,
      CASE WHEN DAY(CAST(LEFT(report_suite_time, 10) AS DATE)) <= 15 THEN '1' ELSE '2' END AS half_month_number,
      last_touch_marketing_channel_name,
      0 AS web_reader_count,
      0 AS web_read_count,
      COUNT(DISTINCT visitor_id) AS app_reader_count,
      SUM(app_read_count) AS app_read_count
    FROM (
      SELECT
        LEFT(report_suite_time, 10) AS report_suite_time,
        visitor_id,
        a.last_touch_channel_name AS last_touch_marketing_channel_name,
        CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END AS app_read_count
      FROM app_hit_data a
      INNER JOIN article_info b
        ON REPLACE(REPLACE(a.sitecore_prop_id, '{', ''), '}', '') = b.sitecore_id
      WHERE exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
      UNION ALL
      SELECT
        LEFT(report_suite_time, 10) AS report_suite_time,
        visitor_id,
        a.last_touch_channel_name AS last_touch_marketing_channel_name,
        CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS app_read_count
      FROM app_hit_data a
      WHERE exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND (LOWER(TRIM(screen_name_evar_text)) LIKE 'blog%'
          AND NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog author%'
          AND NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog date%')
    ) a
    GROUP BY
      LEFT(report_suite_time, 7),
      CASE WHEN DAY(CAST(LEFT(report_suite_time, 10) AS DATE)) <= 15 THEN '1' ELSE '2' END,
      last_touch_marketing_channel_name
  )
SELECT
  Month_date,
  last_touch_marketing_channel_name,
  half_month_number,
  web_reader_count,
  app_reader_count,
  web_read_count,
  app_read_count,
  (web_reader_count + app_reader_count) AS total_reader_count,
  (web_read_count + app_read_count) AS total_read_count
FROM (
  SELECT
    Month_date,
    half_month_number,
    last_touch_marketing_channel_name,
    SUM(web_reader_count) AS web_reader_count,
    SUM(app_reader_count) AS app_reader_count,
    SUM(web_read_count) AS web_read_count,
    SUM(app_read_count) AS app_read_count
  FROM (
    SELECT *, 0 AS app_reader_count, 0 AS app_read_count FROM web_data
    UNION ALL
    SELECT * FROM app_data
  )
  GROUP BY
    Month_date,
    half_month_number,
    last_touch_marketing_channel_name
)
WHERE Month_date >= '2023-01'
