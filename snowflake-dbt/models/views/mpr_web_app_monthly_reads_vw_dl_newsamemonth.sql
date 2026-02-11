{{ config(materialized='view') }}

WITH web_data AS (
    SELECT
      'WEB' AS source_name,
      TO_VARCHAR(EXTRACT(year, TO_DATE(dt))) || '-' || TO_VARCHAR(EXTRACT(month, TO_DATE(dt))) AS year_month,
      sitecore_evar_id AS sitecore_id,
      SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS web_page_views,
      0 AS app_page_view
    FROM web_hit_data
    WHERE 
      exclude_hit = 0
      AND TO_DATE(dt) >= '2023-01-01'
      AND hit_source NOT IN (5,7,8,9)
      AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')
      AND (
        post_evar88 IS NULL OR 
        post_evar88 NOT IN (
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
      AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
    GROUP BY sitecore_evar_id, EXTRACT(year, TO_DATE(dt)), EXTRACT(month, TO_DATE(dt))
  ),
  app_data AS (
    SELECT
      'APP' AS source_name,
      TO_VARCHAR(EXTRACT(year, TO_DATE(SUBSTR(report_suite_time, 1, 10)))) || '-' || TO_VARCHAR(EXTRACT(month, TO_DATE(SUBSTR(report_suite_time, 1, 10)))) AS year_month,
      REPLACE(REPLACE(sitecore_prop_id, '{', ''), '}', '') AS sitecore_id,
      0 AS web_page_views,
      SUM(CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END) AS app_page_views
    FROM app_hit_data
    WHERE
      exclude_hit = 0
      AND hit_source NOT IN (5,7,8,9)
      AND TO_DATE(SUBSTR(report_suite_time, 1, 10)) >= '2023-01-01'
      AND SUBSTR(report_suite_time, 1, 10) IN (
        SELECT DISTINCT date
        FROM web_load_control_file
      )
    GROUP BY 
      REPLACE(REPLACE(sitecore_prop_id, '{', ''), '}', ''),
      EXTRACT(year, TO_DATE(SUBSTR(report_suite_time, 1, 10))),
      EXTRACT(month, TO_DATE(SUBSTR(report_suite_time, 1, 10)))
  ),
  union_app_web AS (
    SELECT * FROM web_data
    UNION ALL
    SELECT * FROM app_data
  )
SELECT
  A.year_month,
  COUNT(DISTINCT A.sitecore_id) AS sid_count,
  (SUM(A.web_page_views) + SUM(A.app_page_view)) AS Pageviews,
 TRUNC((SUM(A.web_page_views) + SUM(A.app_page_view)) / NULLIF(COUNT(DISTINCT A.sitecore_id), 0), 0) AS AVG_Pageviews
FROM
  (
    union_app_web A
    INNER JOIN (
      SELECT DISTINCT
        TO_VARCHAR(EXTRACT(year, TO_DATE(SUBSTR(best_guess_publication_date, 1, 10)))) || '-' || TO_VARCHAR(EXTRACT(month, TO_DATE(SUBSTR(best_guess_publication_date, 1, 10)))) AS year_month,
        REPLACE(REPLACE(sitecore_id, '{', ''), '}', '') AS sitecore_id
      FROM article_info
      WHERE 
        url_text NOT LIKE '%in-the-news%'
        AND LOWER(content_type) = 'article'
        AND url_text NOT LIKE '%the-mckinsey-crossword%'
    ) B
      ON (A.year_month = B.year_month AND A.sitecore_id = B.sitecore_id)
  )
GROUP BY 1
