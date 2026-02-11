{{ config(materialized='view') }}

WITH powerhouse_data AS (
  SELECT DISTINCT powerhouse
  FROM monthly_article_info
  WHERE
    powerhouse <> ''
    AND load_date = CAST(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)) AS VARCHAR)
)
SELECT
  CONCAT(CAST(a.year_y AS VARCHAR), '-', CAST(a.month_m AS VARCHAR)) AS year_month,
  p.powerhouse,
  a.scroll_visitor_count,
  a.scroll_total_time_spent,
  (a.scroll_total_time_spent / a.scroll_visitor_count) AS scroll_average_time_spent
FROM powerhouse_data p
LEFT JOIN (
  SELECT
    a.year_y,
    a.month_m,
    powerhouse,
    COUNT(DISTINCT a.sitecore_id) AS sitecore_id_count,
    COUNT(DISTINCT a.visitor_id) AS scroll_visitor_count,
    SUM(page_time) AS scroll_total_time_spent
  FROM (
    SELECT DISTINCT
      YEAR(TRY_CAST(dt AS DATE)) AS year_y,
      MONTH(TRY_CAST(dt AS DATE)) AS month_m,
      bi.powerhouse,
      REPLACE(REPLACE(a.sitecore_id, '{', ''), '}', '') AS sitecore_id,
      visitor_id,
      pageTime AS page_time
    FROM article_practice_summary a
    INNER JOIN monthly_article_info bi ON bi.sitecore_id = REPLACE(REPLACE(a.sitecore_id, '{', ''), '}', '')
    INNER JOIN rdl_date_table d ON d.full_date = CAST(dt AS DATE)
    WHERE
      LOWER(site_section_2_name) <> 'alumni'
      AND a.sitecore_id <> ''
      AND NOT (url_text LIKE '%in-the-news%')
      AND LOWER(content_type) = 'article'
      AND LOWER(user_server) IN (
        'www.mckinsey.com',
        'www.mckinsey.com.br',
        'www.mckinsey.de',
        'covid-tracker.mckinsey.com',
        'www.mckinsey.org'
      )
      AND site_section_5_name <> 'dGhlLXNlbW'
      AND NOT (
        post_evar88_ua_text IN (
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
        )
      )
      AND dt >= CAST(DATEADD(month, -1, DATE_TRUNC('month', CURRENT_DATE)) AS VARCHAR)
      AND dt < CAST(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)) AS VARCHAR)
      AND powerhouse <> ''
      AND load_date = CAST(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)) AS VARCHAR)
  ) a
  INNER JOIN (
    SELECT DISTINCT
      YEAR(TRY_CAST(dt AS DATE)) AS year_y,
      MONTH(TRY_CAST(dt AS DATE)) AS month_m,
      REPLACE(REPLACE(a.sitecore_id, '{', ''), '}', '') AS sitecore_id,
      visitor_id
    FROM article_practice_summary a
    INNER JOIN monthly_article_info bi ON bi.sitecore_id = REPLACE(REPLACE(a.sitecore_id, '{', ''), '}', '')
    INNER JOIN rdl_date_table d ON d.full_date = CAST(dt AS DATE)
    WHERE
      LOWER(site_section_2_name) <> 'alumni'
      AND LOWER(user_server) IN (
        'www.mckinsey.com',
        'www.mckinsey.com.br',
        'www.mckinsey.de',
        'covid-tracker.mckinsey.com',
        'www.mckinsey.org'
      )
      AND site_section_5_name <> 'dGhlLXNlbW'
      AND SPLIT_PART(scroll_milestone_ippv_page_scroll_dwell_rate_time, '|', 4) = 'true'
      AND NOT (
        post_evar88_ua_text IN (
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
        )
      )
      AND exclude_hit = 0
      AND NOT (hit_source IN (5, 7, 8, 9))
      AND dt >= CAST(DATEADD(month, -1, DATE_TRUNC('month', CURRENT_DATE)) AS VARCHAR)
      AND dt < CAST(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)) AS VARCHAR)
      AND NOT (url_text LIKE '%in-the-news%')
      AND LOWER(content_type) = 'article'
      AND load_date = CAST(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)) AS VARCHAR)
  ) v ON a.visitor_id = v.visitor_id AND a.sitecore_id = v.sitecore_id
  GROUP BY a.year_y, a.month_m, powerhouse
) a ON a.powerhouse = p.powerhouse
