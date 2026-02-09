{{ config(materialized='view') }}

(
   SELECT
     'web' AS source,
     week_start_date,
     last_touch_marketing_channel_name,
     COUNT(DISTINCT visitor_id) AS visitor_id,
     SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view
   FROM
     WEEKLY_DOTCOM_SUMMARY_PARQUET a
   WHERE LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND article_flag_indicator = 'Y'
     AND (last_touch_marketing_channel_name <> '' OR last_touch_marketing_channel_name IS NOT NULL)
     AND (post_evar88_ua_text NOT IN (
         'iPhone MckinseyInsightsApp', 
         'Android Mobile MckinseyInsightsApp', 
         'iPad MckinseyInsightsApp', 
         'MckinseyInsightsApp', 
         'Android MckinseyInsightsApp', 
         'amazon-kendra', 
         'amazon-QBusiness',
         'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
         'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
         'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
         'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
         'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
         'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
         'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
         'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
     ) OR post_evar88_ua_text IS NULL)
     AND CAST(week_start_date AS DATE) >= DATEADD('day', -43, DATE_TRUNC('week', CURRENT_DATE()))
     AND CAST(week_start_date AS DATE) <= DATEADD('day', -8, DATE_TRUNC('week', CURRENT_DATE()))
   GROUP BY 'web', week_start_date, last_touch_marketing_channel_name

   UNION ALL
   
   SELECT
     'app' AS source,
     week_start_date,
     last_touch_marketing_channel_name,
     COUNT(DISTINCT visitor_id) AS visitor_id,
     SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view
   FROM
     WEEKLY_APP_SUMMARY_PARQUET a
   WHERE LOWER(page_name) LIKE 'article%'
     AND page_name <> 'Article'
     AND page_name <> 'ArticleView'
     AND last_touch_marketing_channel_name <> ''
     AND CAST(week_start_date AS DATE) >= DATEADD('day', -43, DATE_TRUNC('week', CURRENT_DATE()))
     AND CAST(week_start_date AS DATE) <= DATEADD('day', -8, DATE_TRUNC('week', CURRENT_DATE()))
   GROUP BY 'app', week_start_date, last_touch_marketing_channel_name
)
