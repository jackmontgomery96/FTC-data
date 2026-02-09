{{ config(materialized='view') }}

SELECT
  s1.section,
  s1.page_view_count AS cur_yr_page_view_count,
  s1.visits_count AS cur_yr_visits_count,
  s1.visitor_count AS cur_yr_visitor_count,
  s2.page_view_count AS prev_yr_page_view_count,
  s2.visits_count AS prev_yr_visits_count,
  s2.visitor_count AS prev_yr_visitor_count
FROM
  (
    SELECT
      section,
      SUM("Page Views") AS page_view_count,
      COUNT(DISTINCT visits) AS visits_count,
      COUNT(DISTINCT visitor_id) AS visitor_count
    FROM
      (
        SELECT
          (CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS "Page Views",
          visits,
          visitor_id,
          (
            CASE
              WHEN s.source_name = 'MGI Research' THEN 'MGI reports'
              WHEN s.source_name = 'MGI In the news' THEN 'MGI In the news'
              WHEN s.source_name = 'McKinsey Health Institute' THEN 'McKinsey Health Institute'
              ELSE 'Practice articles'
            END
          ) AS section
        FROM
          web_hit_data w
          INNER JOIN article_info s ON (w.sitecore_evar_id = s.sitecore_id)
        WHERE
          w.sitecore_evar_id <> ''
          AND lower(trim(w.site_section_2_evar_name)) <> 'alumni'
          AND w.exclude_hit = 0
          AND NOT (w.hit_source IN (5, 7, 8, 9))
          AND lower(s.content_type) IN ('article', 'article - about us')
          AND lower(w.user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
          AND w.dt >= '2024-01-01'
          AND CAST(w.dt AS DATE) <= DATEADD('day', -2, DATE_TRUNC('week', current_date()))
          AND (
            NOT (
              w.post_evar88 IN (
                'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp',
                'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
                'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
                'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
              )
            ) OR w.post_evar88 IS NULL
          )
      ) AS A
    WHERE
      A.section <> ''
    GROUP BY
      section
  ) s1
  LEFT JOIN (
    -- Previous Year Data
    SELECT
      section,
      SUM("Page Views") AS page_view_count,
      COUNT(DISTINCT visits) AS visits_count,
      COUNT(DISTINCT visitor_id) AS visitor_count
    FROM
      (
        SELECT
          (CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS "Page Views",
          visits,
          visitor_id,
          (
            CASE
              WHEN s.source_name = 'MGI Research' THEN 'MGI reports'
              WHEN s.source_name = 'MGI In the news' THEN 'MGI In the news'
              WHEN s.source_name = 'McKinsey Health Institute' THEN 'McKinsey Health Institute'
              ELSE 'Practice articles'
            END
          ) AS section
        FROM
          web_hit_data w
          INNER JOIN article_info s ON (w.sitecore_evar_id = s.sitecore_id)
        WHERE
          w.sitecore_evar_id <> ''
          AND lower(trim(w.site_section_2_evar_name)) <> 'alumni'
          AND w.exclude_hit = 0
          AND NOT (w.hit_source IN (5, 7, 8, 9))
          AND lower(s.content_type) IN ('article', 'article - about us')
          AND lower(w.user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
          AND w.dt >= '2023-01-01'
          AND CAST(w.dt AS DATE) <= DATEADD('day', -2, DATEADD('year', -1, current_date()))
          AND (
            NOT (
              w.post_evar88 IN (
                'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp',
                'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
                'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
                'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
              )
            ) OR w.post_evar88 IS NULL
          )
      ) AS A
    WHERE
      A.section <> ''
    GROUP BY
      section
  ) s2 ON (s1.section = s2.section)
