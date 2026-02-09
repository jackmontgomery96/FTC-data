{{ config(materialized='view') }}

SELECT
  CONCAT(CAST(YEAR(CAST(dt AS DATE)) AS STRING), '-', CAST(MONTH(CAST(dt AS DATE)) AS STRING)) AS year_month,
  SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS PV
FROM
  (web_hit_data w
INNER JOIN article_info ai ON w.sitecore_evar_id = ai.sitecore_id)
INNER JOIN rdl_date_table d ON d.full_date = CAST(dt AS DATE)
WHERE 
  exclude_hit = 0 
  AND NOT hit_source IN (5, 7, 8, 9)
  AND dt >= DATEADD(month, -1, DATE_TRUNC('month', CURRENT_DATE))
  AND dt < DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE))
  AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
  AND (NOT post_evar88 IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88 IS NULL)
  AND NOT url_text LIKE '%in-the-news%'
  AND LOWER(content_type) = 'article'
  AND site_section_5_evar_name <> 'dGhlLXNlbW'
GROUP BY YEAR(CAST(dt AS DATE)), MONTH(CAST(dt AS DATE))
