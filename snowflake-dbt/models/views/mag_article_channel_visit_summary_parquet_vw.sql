{{ config(materialized='view') }}

SELECT
  'web' AS source,
  YEAR(TO_DATE(traffic_date)) AS year_y,
  MONTH(TO_DATE(traffic_date)) AS month_m,
  last_touch_marketing_channel_name,
  COUNT(DISTINCT visitor_id) AS visitor_id,
  SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view
FROM
  monthly_dotcom_summary_parquet a
WHERE 
  LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
  AND user_server IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
  AND site_section_5_evar_name <> 'dGhlLXNlbW'
  AND article_flag_indicator = 'Y'
  AND (last_touch_marketing_channel_name <> '' OR last_touch_marketing_channel_name IS NOT NULL)
  AND (NOT post_evar88_ua_text IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88_ua_text IS NULL)
  AND TO_DATE(traffic_date) >= DATEADD('month', -6, DATE_TRUNC('month', CURRENT_DATE))
  AND TO_DATE(traffic_date) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE))
GROUP BY 'web', YEAR(TO_DATE(traffic_date)), MONTH(TO_DATE(traffic_date)), last_touch_marketing_channel_name

UNION 

SELECT
  'app' AS source,
  YEAR(TO_DATE(traffic_date)) AS year_y,
  MONTH(TO_DATE(traffic_date)) AS month_m,
  last_touch_marketing_channel_name,
  COUNT(DISTINCT visitor_id) AS visitor_id,
  SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view
FROM
  monthly_app_summary_parquet a
WHERE 
  LOWER(page_name) LIKE 'article%'
  AND page_name <> 'Article'
  AND page_name <> 'ArticleView'
  AND last_touch_marketing_channel_name <> ''
  AND TO_DATE(traffic_date) >= DATEADD('month', -6, DATE_TRUNC('month', CURRENT_DATE))
  AND TO_DATE(traffic_date) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE))
GROUP BY 'app', YEAR(TO_DATE(traffic_date)), MONTH(TO_DATE(traffic_date)), last_touch_marketing_channel_name
