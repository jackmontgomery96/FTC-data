{{ config(materialized='view') }}

SELECT
  'web' AS source,
  CONCAT(CAST(YEAR(TRY_CAST(traffic_date AS DATE)) AS VARCHAR), '-', CAST(MONTH(TRY_CAST(traffic_date AS DATE)) AS VARCHAR)) AS year_month,
  w.sitecore_id,
  best_guess_publication_date AS publish_date,
  SUM(print_event_indicator) AS print_count,
  SUM(download_event_indicator) AS download_count,
  SUM(social_media_shares_event_indicator) AS social_media_shares_count,
  SUM(email_a_colleague_event_indicator) AS email_shares_count,
  0 AS app_save_article_count,
  0 AS app_share_article_count,
  SUM(download_success_event_indicator) AS web_download_success_count,
  SUM(print_success_event_indicator) AS web_print_success_count,
  SUM(save_success_event_indicator) AS web_save_success_count
FROM monthly_dotcom_summary_parquet w
INNER JOIN article_info m ON w.sitecore_id = m.sitecore_id
WHERE LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
  AND user_server IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')
  AND site_section_5_evar_name <> 'dGhlLXNlbW'
  AND article_flag_indicator = 'Y'
  AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88_ua_text IS NULL)
  AND TRY_CAST(traffic_date AS DATE) >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE()))
  AND TRY_CAST(traffic_date AS DATE) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE()))
GROUP BY 'web', YEAR(TRY_CAST(traffic_date AS DATE)), MONTH(TRY_CAST(traffic_date AS DATE)), w.sitecore_id, best_guess_publication_date

UNION 

SELECT
  'app' AS source,
  CONCAT(CAST(a.year_y AS VARCHAR), '-', CAST(a.month_m AS VARCHAR)) AS year_month,
  a.sitecore_evar_id AS sitecore_id,
  best_guess_publication_date AS publish_date,
  0 AS print_count,
  0 AS download_count,
  0 AS social_media_shares_count,
  0 AS email_shares_count,
  SUM(save_article_event_indicator) AS app_save_article_count,
  SUM(share_article_event_indicator) AS app_share_article_count,
  0 AS web_download_success_count,
  0 AS web_print_success_count,
  0 AS web_save_success_count
FROM (
   SELECT
     hitid_high,
     hitid_low,
     hit_time,
     YEAR(TRY_CAST(traffic_date AS DATE)) AS year_y,
     MONTH(TRY_CAST(traffic_date AS DATE)) AS month_m,
     sitecore_evar_id,
     best_guess_publication_date,
     save_article_event_indicator,
     share_article_event_indicator,
     ROW_NUMBER() OVER (PARTITION BY hitid_high, hitid_low, hit_time ORDER BY hit_time DESC) AS rn
   FROM monthly_app_summary_parquet ap
   INNER JOIN article_info ai ON ai.sitecore_id = ap.sitecore_evar_id
   WHERE TRY_CAST(traffic_date AS DATE) >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE()))
     AND TRY_CAST(traffic_date AS DATE) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE()))
) a
WHERE a.rn = 1
GROUP BY 'app', a.year_y, a.month_m, a.sitecore_evar_id, best_guess_publication_date;