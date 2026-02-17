{{ config(materialized='view') }}

WITH valid_pages AS (
  SELECT DISTINCT
    web.page_evar_name
  FROM {{ ref('web_hit_data') }} web
  LEFT JOIN (
    SELECT DISTINCT
      sitecore_id,
      CASE
        WHEN source_name = 'McKinsey Quarterly' THEN 'MQ articles'
        WHEN source_name = 'MGI Research' THEN 'MGI reports'
        WHEN source_name = 'MGI In the news' THEN 'MGI In the news'
        WHEN source_name = 'McKinsey Health Institute' THEN 'McKinsey Health Institute'
        ELSE 'Practice articles'
      END AS sitecore_section1
    FROM {{ ref('article_info') }}
    WHERE LOWER(content_type) IN ('article', 'article - about us')
  ) art
    ON TRIM(art.sitecore_id) = TRIM(web.sitecore_evar_id)
  WHERE
    LOWER(web.user_server) IN (
      'www.mckinsey.com',
      'www.mckinsey.com.br',
      'www.mckinsey.de',
      'covid-tracker.mckinsey.com',
      'www.mckinsey.org'
    )
    AND LOWER(TRIM(web.site_section_2_evar_name)) <> 'alumni'
    AND COALESCE(art.sitecore_section1, '') <> ''
    AND art.sitecore_section1 <> 'MGI In the news'
    AND web.site_section_5_evar_name <> 'dGhlLXNlbW'
    AND art.sitecore_section1 IN ('MQ articles', 'Practice articles', 'MGI reports', 'McKinsey Health Institute')
    AND (
      web.post_evar88 IS NULL
      OR web.post_evar88 NOT IN (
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
    AND web.last_touch_marketing_channel_name = 'Email'
)
SELECT
  dt,
  section,
  newsletter_name,
  SUM(page_view_count - (direct_page_view_count + refreshed_page_view_count)) AS recirculation_count
FROM {{ ref('email_dashboard_reads_section_parquet_vw') }}
WHERE
  COALESCE(previous_page_evar_text, '') <> ''
  AND previous_page_evar_text IN (SELECT page_evar_name FROM valid_pages)
GROUP BY
  dt,
  section,
  newsletter_name

