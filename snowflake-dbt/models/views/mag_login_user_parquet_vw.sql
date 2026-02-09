{{ config(materialized='view') }}

WITH
  web_log_in_user AS (
   SELECT
     YEAR(CAST(dt AS DATE)) AS year_y,
     MONTH(CAST(dt AS DATE)) AS month_m,
     COUNT(DISTINCT psid_evar_id) AS web_login_user_count
   FROM
     web_hit_data h
   INNER JOIN rdl_date_table d ON (CAST(dt AS DATE) = d.full_date)
   WHERE ((((((exclude_hit = 0) AND (NOT (hit_source IN (5, 7, 8, 9)))) AND (LOWER(site_section_2_evar_name) <> 'alumni')) AND (LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org'))) AND (site_section_5_evar_name <> 'dGhlLXNlbW') AND ((NOT (post_evar88 IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'))) OR (post_evar88 IS NULL))) AND (CAST(dt AS DATE) >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE))) AND (CAST(dt AS DATE) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE))))
   GROUP BY YEAR(CAST(dt AS DATE)), MONTH(CAST(dt AS DATE))
) 
, app_log_in_user AS (
   SELECT
     YEAR(CAST(dt AS DATE)) AS year_y,
     MONTH(CAST(dt AS DATE)) AS month_m,
     COUNT(DISTINCT ps_prop_id) AS app_login_user_count
   FROM
     app_hit_data h
   INNER JOIN rdl_date_table d ON (CAST(SUBSTR(report_suite_time, 1, 10) AS DATE) = d.full_date)
   WHERE (((exclude_hit = 0) AND (NOT (hit_source IN (5, 7, 8, 9)))) AND (CAST(dt AS DATE) >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE))) AND (CAST(dt AS DATE) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE))) AND (CAST(SUBSTR(report_suite_time, 1, 10) AS DATE) >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE))) AND (CAST(SUBSTR(report_suite_time, 1, 10) AS DATE) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE))))
   GROUP BY YEAR(CAST(dt AS DATE)), MONTH(CAST(dt AS DATE))
) 
SELECT
  CONCAT(CAST(w.year_y AS VARCHAR), '-', CAST(w.month_m AS VARCHAR)) AS year_month,
  w.web_login_user_count,
  a.app_login_user_count
FROM
  web_log_in_user w
INNER JOIN app_log_in_user a ON ((w.year_y = a.year_y) AND (w.month_m = a.month_m))
ORDER BY w.year_y ASC, w.month_m DESC
