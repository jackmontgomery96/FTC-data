{{ config(materialized='view') }}

WITH weekly_dotcom AS (
  SELECT
    YEAR(TRY_CAST(traffic_date AS DATE)) AS year_y,
    MONTH(TRY_CAST(traffic_date AS DATE)) AS month_m,
    previous_page_evar_text,
    CASE
      WHEN sitecore_section IN ('MQ articles', 'MGI reports', 'McKinsey Health Institute') THEN 'Practice articles'
      ELSE sitecore_section
    END AS sitecore_section,
    CASE
      WHEN post_page_event = 0 AND (COALESCE(previous_page_evar_text, '') = '') THEN 1 ELSE 0
    END AS direct_page_view,
    CASE
      WHEN post_page_event = 0
        AND (COALESCE(previous_page_evar_text, '') = COALESCE(page_evar_name, ''))
        AND (COALESCE(previous_page_evar_text, '') <> '')
        THEN 1 ELSE 0
    END AS refreshed_page_view,
    CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS page_views,
    visits,
    visitor_id
  FROM monthly_dotcom_summary_parquet
  WHERE LOWER(user_server) IN (
    'www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
    AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
    AND article_flag_indicator = 'Y'
    AND sitecore_section <> ''
    AND sitecore_section <> 'MGI In the news'
    AND site_section_5_evar_name <> 'dGhlLXNlbW'
    AND (
      NOT post_evar88_ua_text IN (
        'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
        'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
        'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
      )
      OR post_evar88_ua_text IS NULL
    )
    AND TRY_CAST(traffic_date AS DATE) >= DATEADD(month, -2, DATE_TRUNC(month, CURRENT_DATE()))
    AND TRY_CAST(traffic_date AS DATE) < DATEADD(month, 0, DATE_TRUNC(month, CURRENT_DATE()))
)
SELECT
  CONCAT(CAST(year_y AS VARCHAR), '-', CAST(month_m AS VARCHAR)) AS year_month,
  sitecore_section AS section,
  previous_page_evar_text,
  SUM(page_views) AS page_view_count,
  SUM(direct_page_view) AS direct_page_view_count,
  SUM(refreshed_page_view) AS refreshed_page_view_count,
  COUNT(DISTINCT visits) AS visit_count,
  COUNT(DISTINCT visitor_id) AS unique_visitor_count
FROM weekly_dotcom
GROUP BY year_y, month_m, sitecore_section, previous_page_evar_text

UNION ALL

SELECT
  CONCAT(CAST(year_y AS VARCHAR), '-', CAST(month_m AS VARCHAR)) AS year_month,
  section,
  previous_page_evar_text,
  SUM("Page Views") AS page_view_count,
  SUM(direct_page_view) AS direct_page_view_count,
  SUM(refreshed_page_view) AS refreshed_page_view_count,
  COUNT(DISTINCT visits) AS visits_count,
  COUNT(DISTINCT visitor_id) AS visitor_count
FROM (
  SELECT
    YEAR(TRY_CAST(traffic_date AS DATE)) AS year_y,
    MONTH(TRY_CAST(traffic_date AS DATE)) AS month_m,
    CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS "Page Views",
    CASE WHEN post_page_event = 0 AND (COALESCE(previous_page_evar_text, '') = '') THEN 1 ELSE 0 END AS direct_page_view,
    CASE
      WHEN post_page_event = 0 AND (COALESCE(previous_page_evar_text, '') = COALESCE(page_evar_name, ''))
        AND (COALESCE(previous_page_evar_text, '') <> '')
        THEN 1 ELSE 0
    END AS refreshed_page_view,
    visits,
    previous_page_evar_text,
    visitor_id,
    'New at McKinsey Blog' AS section
  FROM monthly_dotcom_summary_parquet
  WHERE LOWER(user_server) IN (
    'www.mckinsey.com','www.mckinsey.com.br','www.mckinsey.de','covid-tracker.mckinsey.com','www.mckinsey.org')
    AND LOWER(site_section_2_evar_name) = 'about-us'
    AND LOWER(site_section_3_evar_name) = 'new-at-mckinsey-blog'
    AND (
      NOT post_evar88_ua_text IN (
        'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
        'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
        'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
      )
      OR post_evar88_ua_text IS NULL
    )
    AND TRY_CAST(traffic_date AS DATE) >= DATEADD(month, -2, DATE_TRUNC(month, CURRENT_DATE()))
    AND TRY_CAST(traffic_date AS DATE) < DATEADD(month, 0, DATE_TRUNC(month, CURRENT_DATE()))
) sub
WHERE section <> ''
GROUP BY year_y, month_m, section, previous_page_evar_text

UNION ALL

SELECT
  CONCAT(CAST(year_y AS VARCHAR), '-', CAST(month_m AS VARCHAR)) AS year_month,
  section,
  previous_page_evar_text,
  SUM("Page Views") AS page_view_count,
  SUM(direct_page_view) AS direct_page_view_count,
  SUM(refreshed_page_view) AS refreshed_page_view_count,
  COUNT(DISTINCT visits) AS visits_count,
  COUNT(DISTINCT visitor_id) AS visitor_count
FROM (
  SELECT
    YEAR(TRY_CAST(traffic_date AS DATE)) AS year_y,
    MONTH(TRY_CAST(traffic_date AS DATE)) AS month_m,
    CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS "Page Views",
    CASE WHEN post_page_event = 0 AND (COALESCE(previous_page_evar_text, '') = '') THEN 1 ELSE 0 END AS direct_page_view,
    CASE
      WHEN post_page_event = 0 AND (COALESCE(previous_page_evar_text, '') = COALESCE(page_evar_name, ''))
        AND (COALESCE(previous_page_evar_text, '') <> '')
        THEN 1 ELSE 0
    END AS refreshed_page_view,
    previous_page_evar_text,
    visits,
    visitor_id,
    CASE
      WHEN LOWER(site_section_2_evar_name) = 'mgi' THEN 'MGI'
      WHEN LOWER(site_section_2_evar_name) = 'mhi' THEN 'MHI'
      ELSE ''
    END AS section
  FROM monthly_dotcom_summary_parquet
  WHERE LOWER(user_server) IN (
      'www.mckinsey.com','www.mckinsey.com.br','www.mckinsey.de','covid-tracker.mckinsey.com','www.mckinsey.org'
    )
    AND NOT LOWER(page_type_evar_name) IN ('article', 'article - about us')
    AND (
      NOT post_evar88_ua_text IN (
        'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
        'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
        'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
      )
      OR post_evar88_ua_text IS NULL
    )
    AND TRY_CAST(traffic_date AS DATE) >= DATEADD(month, -2, DATE_TRUNC(month, CURRENT_DATE()))
    AND TRY_CAST(traffic_date AS DATE) < DATEADD(month, 0, DATE_TRUNC(month, CURRENT_DATE()))
) sub2
WHERE section <> ''
GROUP BY year_y, month_m, section, previous_page_evar_text

ORDER BY year_month DESC
