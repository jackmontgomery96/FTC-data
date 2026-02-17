{{ config(materialized='view') }}

WITH date_range AS (
    SELECT
      DATE_TRUNC('year', DATEADD('month', -1, CURRENT_DATE())) AS cur_yr_start,
      DATEADD('day', -1, DATE_TRUNC('month', CURRENT_DATE())) AS cur_yr_end,
      DATEADD('year', -1, DATE_TRUNC('year', DATEADD('month', -1, CURRENT_DATE()))) AS prev_yr_start,
      DATEADD('year', -1, DATEADD('day', -1, DATE_TRUNC('month', CURRENT_DATE()))) AS prev_yr_end
  ),
  base_data AS (
    SELECT
      w.visits,
      w.visitor_id,
      (CASE WHEN w.post_page_event = 0 THEN 1 ELSE 0 END) AS page_views,
      (
        CASE
          WHEN s.source_name = 'MGI Research' THEN 'MGI reports'
          WHEN s.source_name = 'MGI In the news' THEN 'MGI In the news'
          WHEN s.source_name = 'McKinsey Health Institute' THEN 'McKinsey Health Institute'
          ELSE 'Practice articles'
        END
      ) AS section,
      w.dt
    FROM
      {{ ref('article_practice_summary') }} AS w
      INNER JOIN {{ ref('article_info') }} AS s ON w.sitecore_id = s.sitecore_id
    WHERE
      w.sitecore_id <> ''
      AND LOWER(TRIM(w.site_section_2_name)) <> 'alumni'
      AND w.exclude_hit = 0
      AND w.hit_source NOT IN (5, 7, 8, 9)
      AND s.content_type = 'Article'
      AND LOWER(w.user_server) IN (
        'www.mckinsey.com',
        'www.mckinsey.com.br',
        'www.mckinsey.de',
        'covid-tracker.mckinsey.com',
        'www.mckinsey.org'
      )
      AND w.post_evar88_ua_text NOT IN (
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
  ),
  current_year_summary AS (
    SELECT
      section,
      SUM(page_views) AS page_view_count,
      COUNT(DISTINCT visits) AS visits_count,
      COUNT(DISTINCT visitor_id) AS visitor_count
    FROM base_data, date_range
    WHERE
      dt BETWEEN date_range.cur_yr_start AND date_range.cur_yr_end
      AND section <> ''
    GROUP BY
      section
  ),
  previous_year_summary AS (
    SELECT
      section,
      SUM(page_views) AS page_view_count,
      COUNT(DISTINCT visits) AS visits_count,
      COUNT(DISTINCT visitor_id) AS visitor_count
    FROM base_data, date_range
    WHERE
      dt BETWEEN date_range.prev_yr_start AND date_range.prev_yr_end
      AND section <> ''
    GROUP BY
      section
  )
SELECT
  s1.section,
  s1.page_view_count AS cur_yr_page_view_count,
  s1.visits_count AS cur_yr_visits_count,
  s1.visitor_count AS cur_yr_visitor_count,
  s2.page_view_count AS prev_yr_page_view_count,
  s2.visits_count AS prev_yr_visits_count,
  s2.visitor_count AS prev_yr_visitor_count
FROM
  current_year_summary s1
  LEFT JOIN previous_year_summary s2 ON s1.section = s2.section
