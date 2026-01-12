{{ config(materialized='view') }}

WITH
  powerhouse_data AS (
   SELECT DISTINCT powerhouse
   FROM
     monthly_article_info
   WHERE (powerhouse <> '' AND load_date = TO_VARCHAR(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE))))
) 
, web_data AS (
   SELECT
     'web' AS source
   , YEAR(TO_DATE(dt)) AS year_y
   , MONTH(TO_DATE(dt)) AS month_m
   , powerhouse
   , a.sitecore_id
   , SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS web_reads
   , COUNT(DISTINCT visitor_id) AS web_readers
   FROM
     (article_practice_summary a
   INNER JOIN monthly_article_info b ON a.sitecore_id = b.sitecore_id)
   INNER JOIN rdl_date_table d ON d.full_date = TO_DATE(dt)
   WHERE exclude_hit = 0 
     AND dt >= TO_VARCHAR(DATEADD(month, -1, DATE_TRUNC('month', CURRENT_DATE)))
     AND dt < TO_VARCHAR(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)))
     AND NOT hit_source IN (5, 7, 8, 9)
     AND NOT url_text LIKE '%in-the-news%'
     AND LOWER(content_type) = 'article'
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND site_section_5_name <> 'dGhlLXNlbW'
     AND (NOT post_evar88_ua_text IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88_ua_text IS NULL)
     AND load_date = TO_VARCHAR(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)))
   GROUP BY 'web', YEAR(TO_DATE(dt)), MONTH(TO_DATE(dt)), powerhouse, a.sitecore_id
) 
, app_data AS (
   SELECT
     'App' AS source
   , YEAR(TO_DATE(SUBSTR(report_suite_time, 1, 10))) AS year_y
   , MONTH(TO_DATE(SUBSTR(report_suite_time, 1, 10))) AS month_m
   , powerhouse
   , REPLACE(REPLACE(a.sitecore_prop_id, '{', ''), '}', '') AS sitecore_id
   , SUM(CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END) AS app_reads
   , COUNT(DISTINCT visitor_id) AS app_readers
   FROM
     (app_hit_data a
   INNER JOIN monthly_article_info b ON REPLACE(REPLACE(a.sitecore_prop_id, '{', ''), '}', '') = b.sitecore_id)
   INNER JOIN rdl_date_table d ON d.full_date = TO_DATE(SUBSTR(report_suite_time, 1, 10))
   WHERE exclude_hit = 0 
     AND NOT hit_source IN (5, 7, 8, 9)
     AND SUBSTR(report_suite_time, 1, 10) >= TO_VARCHAR(DATEADD(month, -1, DATE_TRUNC('month', CURRENT_DATE)))
     AND SUBSTR(report_suite_time, 1, 10) < TO_VARCHAR(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)))
     AND NOT url_text LIKE '%in-the-news%'
     AND LOWER(content_type) = 'article'
     AND SUBSTR(report_suite_time, 1, 10) IN (SELECT DISTINCT date FROM web_load_control_file)
     AND load_date = TO_VARCHAR(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)))
   GROUP BY 'App', YEAR(TO_DATE(SUBSTR(report_suite_time, 1, 10))), MONTH(TO_DATE(SUBSTR(report_suite_time, 1, 10))), powerhouse, REPLACE(REPLACE(a.sitecore_prop_id, '{', ''), '}', '')
) 
SELECT
  CONCAT(CAST(w.year_y AS VARCHAR), '-', CAST(w.month_m AS VARCHAR)) AS year_month
, p.powerhouse
, SUM(COALESCE(web_reads, 0) + COALESCE(app_reads, 0)) AS total_page_view
, SUM(COALESCE(web_readers, 0) + COALESCE(app_readers, 0)) AS total_reader_count
FROM
  (powerhouse_data p
LEFT JOIN web_data w ON w.powerhouse = p.powerhouse)
LEFT JOIN app_data c ON w.sitecore_id = c.sitecore_id AND w.powerhouse = c.powerhouse AND w.year_y = c.year_y AND w.month_m = c.month_m
GROUP BY w.year_y, w.month_m, p.powerhouse;