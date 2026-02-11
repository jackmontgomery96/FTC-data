{{ config(materialized='view') }}

WITH weekly_dotcom1 AS (
    SELECT
      YEAR(TRY_CAST(dt AS DATE)) AS year_y,
      MONTH(TRY_CAST(dt AS DATE)) AS month_m,
      previous_page_evar_text,
      CASE
        WHEN LOWER(TRIM(article_source_evar_name)) = 'mckinsey quarterly' THEN 'MQ articles'
        WHEN LOWER(TRIM(article_source_evar_name)) = 'mgi research' THEN 'MGI reports'
        WHEN LOWER(TRIM(article_source_evar_name)) = 'mgi in the news' THEN 'MGI In the news'
        WHEN LOWER(TRIM(article_source_evar_name)) = 'mckinsey health institute' THEN 'McKinsey Health Institute'
        ELSE 'Practice articles'
      END AS sitecore_section1,
      CASE WHEN post_page_event = 0 AND (previous_page_evar_text = '' OR previous_page_evar_text IS NULL) THEN 1 ELSE 0 END AS direct_page_view,
      CASE WHEN post_page_event = 0 AND previous_page_evar_text = page_evar_name AND (previous_page_evar_text IS NOT NULL OR previous_page_evar_text <> '') THEN 1 ELSE 0 END AS refreshed_page_view,
      CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS Page_Views,
      visits,
      visitor_id,
      login_status_evar_name
    FROM web_hit_data
    WHERE
      exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
      AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
      AND CASE WHEN LOWER(page_type_evar_name) IN ('article', 'article - about us') AND sitecore_evar_id <> '' THEN 'Y' ELSE 'N' END = 'Y'
      AND site_section_5_evar_name <> 'dGhlLXNlbW'
      AND (post_evar88 IS NULL OR NOT post_evar88 IN (
        'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
        'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
        'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
      ))
      AND LEFT(report_suite_time, 10) >= '2024-01-01'
      AND LEFT(report_suite_time, 10) <= '2024-12-31'
      AND LOWER(TRIM(article_source_evar_name)) IN (
        SELECT LOWER(source_name) FROM article_info
      )
      AND LOWER(TRIM(article_source_evar_name)) <> ''
      AND LOWER(TRIM(article_source_evar_name)) <> 'mgi in the news'
  ),
  weekly_dotcom AS (
    SELECT *,
      CASE
        WHEN sitecore_section1 IN ('MQ articles', 'MGI reports', 'McKinsey Health Institute') THEN 'Practice articles'
        ELSE sitecore_section1
      END AS sitecore_section
    FROM weekly_dotcom1
  )
SELECT
  CONCAT(CAST(year_y AS VARCHAR), '-', CAST(month_m AS VARCHAR)) AS year_month,
  sitecore_section AS section,
  previous_page_evar_text,
  SUM(Page_Views) AS page_view_count,
  SUM(direct_page_view) AS direct_page_view_count,
  SUM(refreshed_page_view) AS refreshed_page_view_count,
  COUNT(DISTINCT visits) AS visit_count,
  COUNT(DISTINCT visitor_id) AS unique_visitor_count,
  login_status_evar_name
FROM weekly_dotcom
GROUP BY year_y, month_m, sitecore_section, previous_page_evar_text, login_status_evar_name

UNION

SELECT
  CONCAT(CAST(year_y AS VARCHAR), '-', CAST(month_m AS VARCHAR)) AS year_month,
  section,
  previous_page_evar_text,
  SUM(Page_Views) AS page_view_count,
  SUM(direct_page_view) AS direct_page_view_count,
  SUM(refreshed_page_view) AS refreshed_page_view_count,
  COUNT(DISTINCT visits) AS visits_count,
  COUNT(DISTINCT visitor_id) AS visitor_count,
  login_status_evar_name
FROM (
  SELECT
    YEAR(TRY_CAST(dt AS DATE)) AS year_y,
    MONTH(TRY_CAST(dt AS DATE)) AS month_m,
    CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS Page_Views,
    CASE WHEN post_page_event = 0 AND (previous_page_evar_text = '' OR previous_page_evar_text IS NULL) THEN 1 ELSE 0 END AS direct_page_view,
    CASE WHEN post_page_event = 0 AND previous_page_evar_text = page_evar_name AND (previous_page_evar_text IS NOT NULL OR previous_page_evar_text <> '') THEN 1 ELSE 0 END AS refreshed_page_view,
    visits,
    previous_page_evar_text,
    visitor_id,
    'New at McKinsey Blog' AS section,
    login_status_evar_name
  FROM web_hit_data
  WHERE
    exclude_hit = 0
    AND hit_source NOT IN (5, 7, 8, 9)
    AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
    AND LOWER(TRIM(site_section_2_evar_name)) = 'about-us'
    AND LOWER(site_section_3_evar_name) = 'new-at-mckinsey-blog'
    AND (post_evar88 IS NULL OR NOT post_evar88 IN (
      'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
      'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
      'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
    ))
    AND LEFT(report_suite_time, 10) >= '2024-01-01'
    AND LEFT(report_suite_time, 10) <= '2024-12-31'
  UNION ALL
  SELECT
    YEAR(TRY_CAST(dt AS DATE)) AS year_y,
    MONTH(TRY_CAST(dt AS DATE)) AS month_m,
    CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS Page_Views,
    CASE WHEN post_page_event = 0 AND (previous_page_evar_text = '' OR previous_page_evar_text IS NULL) THEN 1 ELSE 0 END AS direct_page_view,
    CASE WHEN post_page_event = 0 AND previous_page_evar_text = page_evar_name AND (previous_page_evar_text IS NOT NULL OR previous_page_evar_text <> '') THEN 1 ELSE 0 END AS refreshed_page_view,
    visits,
    previous_page_evar_text,
    visitor_id,
    CASE
      WHEN LOWER(site_section_2_evar_name) = 'mgi' THEN 'MGI'
      WHEN LOWER(site_section_2_evar_name) = 'mhi' THEN 'MHI'
      ELSE ''
    END AS section,
    login_status_evar_name
  FROM web_hit_data
  WHERE
    exclude_hit = 0
    AND hit_source NOT IN (5, 7, 8, 9)
    AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
    AND NOT LOWER(page_type_evar_name) IN ('article', 'article - about us')
    AND (post_evar88 IS NULL OR NOT post_evar88 IN (
      'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
      'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
      'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
    ))
    AND LEFT(report_suite_time, 10) >= '2024-01-01'
    AND LEFT(report_suite_time, 10) <= '2024-12-31'
)
WHERE section <> ''
GROUP BY year_y, month_m, section, previous_page_evar_text, login_status_evar_name
ORDER BY year_month DESC
