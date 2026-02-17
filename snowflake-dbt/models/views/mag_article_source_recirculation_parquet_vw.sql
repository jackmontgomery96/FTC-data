{{ config(materialized='view') }}

WITH weekly_dotcom AS (
  SELECT DISTINCT page_evar_name
  FROM {{ ref('monthly_dotcom_summary_parquet') }}
  WHERE
    LOWER(user_server) IN (
      'www.mckinsey.com',
      'www.mckinsey.com.br',
      'www.mckinsey.de',
      'covid-tracker.mckinsey.com',
      'www.mckinsey.org'
    )
    AND site_section_5_evar_name <> 'dGhlLXNlbW'
    AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
    AND sitecore_section IN ('MQ articles', 'Practice articles', 'MGI reports', 'McKinsey Health Institute')
    AND sitecore_section <> 'MGI In the news'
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
    AND TRY_CAST(traffic_date AS DATE) >= DATEADD(month, -2, DATE_TRUNC('month', CURRENT_DATE))
    AND TRY_CAST(traffic_date AS DATE) < DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE))
)
SELECT
  year_month,
  section,
  SUM(recirculation_count) AS recirculation_count
FROM (
  SELECT
    year_month,
    section,
    previous_page_evar_text,
    SUM(page_view_count),
    SUM(direct_page_view_count),
    SUM(refreshed_page_view_count),
    SUM(page_view_count - (direct_page_view_count + refreshed_page_view_count)) AS recirculation_count
  FROM (
    SELECT
      previous_page_evar_text,
      section,
      year_month,
      page_view_count,
      direct_page_view_count,
      refreshed_page_view_count
    FROM mag_article_source_reads_parquet_vw
    WHERE
      year_month >= TO_VARCHAR(DATEADD(month, -2, DATE_TRUNC('month', CURRENT_DATE)), 'YYYY-MM')
      AND year_month <= TO_VARCHAR(DATEADD(month, -1, DATE_TRUNC('month', CURRENT_DATE)), 'YYYY-M')
  )
  GROUP BY year_month, section, previous_page_evar_text
)
WHERE
  previous_page_evar_text IN (SELECT DISTINCT page_evar_name FROM weekly_dotcom)
  AND previous_page_evar_text <> ''
GROUP BY year_month, section
