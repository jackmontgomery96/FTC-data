{{ config(materialized='view') }}

SELECT
  CONCAT(CAST(c.year_y AS VARCHAR), '-', CAST(c.month_m AS VARCHAR)) AS year_month,
  c.sitecore_id,
  v.total_visitor_count,
  v.total_page_view,
  c.visitor_level_scroll_visitor_count,
  c.visitor_level_total_time_spent,
  d.hit_level_scroll_visitor_count,
  d.hit_level_total_time_spent
FROM
  (
    SELECT
      a.year_y,
      a.month_m,
      a.sitecore_id,
      COUNT(DISTINCT a.visitor_id) AS total_visitor_count,
      SUM(page_view) AS total_page_view
    FROM
      (
        SELECT
          YEAR(TO_DATE(traffic_date)) AS year_y,
          MONTH(TO_DATE(traffic_date)) AS month_m,
          sitecore_id,
          visitor_id,
          page_view
        FROM
          monthly_dotcom_summary_parquet a
        WHERE
          LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
          AND article_flag_indicator = 'Y'
          AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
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
          AND TO_DATE(traffic_date) >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE))
          AND TO_DATE(traffic_date) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE))
          AND site_section_5_evar_name <> 'dGhlLXNlbW'
      ) a
    GROUP BY a.year_y, a.month_m, a.sitecore_id
  ) v
LEFT JOIN (
  SELECT
    a.year_y,
    a.month_m,
    a.sitecore_id,
    COUNT(DISTINCT a.visitor_id) AS visitor_level_scroll_visitor_count,
    SUM(page_time) AS visitor_level_total_time_spent
  FROM
    (
      SELECT DISTINCT
        YEAR(TO_DATE(traffic_date)) AS year_y,
        MONTH(TO_DATE(traffic_date)) AS month_m,
        sitecore_id,
        visitor_id,
        page_time
      FROM
        monthly_dotcom_summary_parquet a
      WHERE
        LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
        AND article_flag_indicator = 'Y'
        AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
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
        AND TO_DATE(traffic_date) >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE))
        AND TO_DATE(traffic_date) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE))
        AND site_section_5_evar_name <> 'dGhlLXNlbW'
    ) a
    INNER JOIN (
      SELECT DISTINCT
        sitecore_id,
        visitor_id,
        YEAR(TO_DATE(traffic_date)) AS year_y,
        MONTH(TO_DATE(traffic_date)) AS month_m
      FROM
        monthly_dotcom_summary_parquet
      WHERE
        scroll_30_percent_indicator = 1
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
        AND article_flag_indicator = 'Y'
        AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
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
        AND TO_DATE(traffic_date) >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE))
        AND TO_DATE(traffic_date) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE))
        AND site_section_5_evar_name <> 'dGhlLXNlbW'
    ) i ON (i.visitor_id = a.visitor_id AND i.sitecore_id = a.sitecore_id AND i.year_y = a.year_y AND i.month_m = a.month_m)
  GROUP BY a.sitecore_id, a.year_y, a.month_m
) c ON (c.sitecore_id = v.sitecore_id AND c.year_y = v.year_y AND c.month_m = v.month_m)
LEFT JOIN (
  SELECT
    YEAR(TO_DATE(traffic_date)) AS year_y,
    MONTH(TO_DATE(traffic_date)) AS month_m,
    sitecore_id,
    COUNT(DISTINCT visitor_id) AS hit_level_scroll_visitor_count,
    SUM(page_time) AS hit_level_total_time_spent
  FROM
    monthly_dotcom_summary_parquet
  WHERE
    scroll_30_percent_indicator = 1
    AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
    AND article_flag_indicator = 'Y'
    AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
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
    AND TO_DATE(traffic_date) >= DATEADD('month', -2, DATE_TRUNC('month', CURRENT_DATE))
    AND TO_DATE(traffic_date) < DATEADD('month', 0, DATE_TRUNC('month', CURRENT_DATE))
    AND site_section_5_evar_name <> 'dGhlLXNlbW'
  GROUP BY sitecore_id, YEAR(TO_DATE(traffic_date)), MONTH(TO_DATE(traffic_date))
) d ON (d.sitecore_id = v.sitecore_id AND d.year_y = v.year_y AND d.month_m = v.month_m);