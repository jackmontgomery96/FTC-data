{{ config(materialized='view') }}

SELECT
  'web' AS source,
  CONCAT(CAST(year_y AS VARCHAR), '-', CAST(month_m AS VARCHAR)) AS year_month,
  SUM(page_view) AS Page_Views,
  COUNT(DISTINCT visits) AS visit_count,
  COUNT(DISTINCT visitor_id) AS unique_visitor_count,
  SUM(page_time) AS total_time_spent,
  SUM(CASE WHEN (visit_count = 1 AND page_view = 1) THEN 1 ELSE 0 END) AS bounce
FROM
  (
   SELECT *
   FROM
     (
      SELECT
        YEAR(TO_DATE(traffic_date)) AS year_y,
        MONTH(TO_DATE(traffic_date)) AS month_m,
        page_view,
        visits,
        visitor_id,
        page_time,
        ROW_NUMBER() OVER (PARTITION BY hitid_high, hitid_low ORDER BY post_customer_hit_time DESC) AS rn,
        COUNT(*) OVER (PARTITION BY visits ORDER BY post_customer_hit_time DESC) AS visit_count
      FROM
        monthly_dotcom_summary_parquet
      WHERE (
        (
          LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
          AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
        ) 
        AND (
          NOT (post_evar88_ua_text IN (
            'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 
            'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
          )) 
          OR post_evar88_ua_text IS NULL
        )
      ) 
      AND site_section_5_evar_name <> 'dGhlLXNlbW' 
      AND TO_DATE(traffic_date) >= DATEADD(month, -2, DATE_TRUNC('month', CURRENT_DATE)) 
      AND TO_DATE(traffic_date) < DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE))
   ) 
   WHERE rn = 1
) 
GROUP BY year_y, month_m
UNION SELECT
  'app' AS source,
  CONCAT(CAST(year_y AS VARCHAR), '-', CAST(month_m AS VARCHAR)) AS year_month,
  SUM(page_view) AS Page_Views,
  COUNT(DISTINCT visits) AS visit_count,
  COUNT(DISTINCT visitor_id) AS unique_visitor_count,
  SUM(page_time) AS total_time_spent,
  0 AS bounce
FROM
  (
   SELECT
     YEAR(TO_DATE(traffic_date)) AS year_y,
     MONTH(TO_DATE(traffic_date)) AS month_m,
     page_view,
     visits,
     visitor_id,
     page_time,
     ROW_NUMBER() OVER (PARTITION BY hitid_high, hitid_low, hit_time ORDER BY hit_time DESC) AS rn
   FROM
     monthly_app_summary_parquet
   WHERE TO_DATE(traffic_date) >= DATEADD(month, -2, DATE_TRUNC('month', CURRENT_DATE)) 
     AND TO_DATE(traffic_date) < DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE))
) a
WHERE a.rn = 1
GROUP BY year_y, month_m
