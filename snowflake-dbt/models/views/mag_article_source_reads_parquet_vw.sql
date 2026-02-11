{{ config(materialized='view') }}

WITH weekly_dotcom AS (
    SELECT
        YEAR(TRY_CAST(traffic_date AS DATE)) AS year_y,
        MONTH(TRY_CAST(traffic_date AS DATE)) AS month_m,
        previous_page_evar_text,
        CASE WHEN sitecore_section IN ('MQ articles', 'MGI reports', 'McKinsey Health Institute')
            THEN 'Practice articles'
            ELSE sitecore_section
        END AS sitecore_section,
        CASE WHEN post_page_event = 0 AND (previous_page_evar_text = '' OR previous_page_evar_text IS NULL)
            THEN 1 ELSE 0 END AS direct_page_view,
        CASE WHEN post_page_event = 0 AND previous_page_evar_text = page_evar_name
            AND (previous_page_evar_text IS NOT NULL OR previous_page_evar_text <> '')
            THEN 1 ELSE 0 END AS refreshed_page_view,
        CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS Page_Views,
        visits,
        visitor_id
    FROM monthly_dotcom_summary_parquet
    WHERE LOWER(user_server) IN (
            'www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de',
            'covid-tracker.mckinsey.com', 'www.mckinsey.org'
        )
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
    SUM(Page_Views) AS page_view_count,
    SUM(direct_page_view) AS direct_page_view_count,
    SUM(refreshed_page_view) AS refreshed_page_view_count,
    COUNT(DISTINCT visits) AS visit_count,
    COUNT(DISTINCT visitor_id) AS unique_visitor_count
FROM weekly_dotcom
GROUP BY year_y, month_m, sitecore_section, previous_page_evar_text

UNION

SELECT
    CONCAT(CAST(sub.year_y AS VARCHAR), '-', CAST(sub.month_m AS VARCHAR)) AS year_month,
    sub.section,
    sub.previous_page_evar_text,
    SUM(sub."Page Views") AS page_view_count,
    SUM(sub.direct_page_view) AS direct_page_view_count,
    SUM(sub.refreshed_page_view) AS refreshed_page_view_count,
    COUNT(DISTINCT sub.visits) AS visits_count,
    COUNT(DISTINCT sub.visitor_id) AS visitor_count
FROM (
    SELECT
        YEAR(TRY_CAST(traffic_date AS DATE)) AS year_y,
        MONTH(TRY_CAST(traffic_date AS DATE)) AS month_m,
        CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS "Page Views",
        CASE WHEN post_page_event = 0 AND (previous_page_evar_text = '' OR previous_page_evar_text IS NULL) THEN 1 ELSE 0 END AS direct_page_view,
        CASE WHEN post_page_event = 0 AND previous_page_evar_text = page_evar_name
            AND (previous_page_evar_text IS NOT NULL OR previous_page_evar_text <> '') THEN 1 ELSE 0 END AS refreshed_page_view,
        visits,
        previous_page_evar_text,
        visitor_id,
        'New at McKinsey Blog' AS section
    FROM monthly_dotcom_summary_parquet
    WHERE LOWER(user_server) IN (
        'www.mckinsey.com', 'www.mckinsey.com.br',
        'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org'
    )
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
WHERE sub.section <> ''
GROUP BY sub.year_y, sub.month_m, sub.section, sub.previous_page_evar_text

UNION ALL

SELECT
    CONCAT(CAST(sub2.year_y AS VARCHAR), '-', CAST(sub2.month_m AS VARCHAR)) AS year_month,
    sub2.section,
    sub2.previous_page_evar_text,
    SUM(sub2."Page Views") AS page_view_count,
    SUM(sub2.direct_page_view) AS direct_page_view_count,
    SUM(sub2.refreshed_page_view) AS refreshed_page_view_count,
    COUNT(DISTINCT sub2.visits) AS visits_count,
    COUNT(DISTINCT sub2.visitor_id) AS visitor_count
FROM (
    SELECT
        YEAR(TRY_CAST(traffic_date AS DATE)) AS year_y,
        MONTH(TRY_CAST(traffic_date AS DATE)) AS month_m,
        CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS "Page Views",
        CASE WHEN post_page_event = 0 AND (previous_page_evar_text = '' OR previous_page_evar_text IS NULL) THEN 1 ELSE 0 END AS direct_page_view,
        CASE WHEN post_page_event = 0 AND previous_page_evar_text = page_evar_name
            AND (previous_page_evar_text IS NOT NULL OR previous_page_evar_text <> '') THEN 1 ELSE 0 END AS refreshed_page_view,
        previous_page_evar_text,
        visits,
        visitor_id,
        CASE
            WHEN LOWER(page_name) = 'home|mckinsey and company'
                OR sitecore_id = '367E4041-0C4A-4A6D-99D7-7D83F5A73EA7'
                OR LOWER(page_name) = 'page: homepage'
                OR LOWER(page_name) = 'home page' THEN 'Home'
            WHEN page_type_evar_name = 'Expertise' THEN 'practice'
            WHEN page_type_evar_name LIKE 'Practice%' THEN 'practice'
            WHEN (LOWER(page_type_evar_name) IN ('blog post', 'blog post - practices capabilities', 'blog post - practices industries')
                AND LOWER(site_section_2_evar_name) IN ('business-functions', 'industries', 'capabilities'))
                OR LOWER(page_type_evar_name) IN ('blog post - practices capabilities', 'blog post - practices industries') THEN 'practice'
            WHEN (LOWER(site_section_2_evar_name) = 'client_service'
                AND (site_section_3_evar_name IS NOT NULL OR site_section_3_evar_name <> '')
                AND NOT LOWER(page_name) LIKE 'latest thinking:%'
                AND NOT LOWER(page_name) LIKE 'people:%') THEN 'practice'
            WHEN page_type_evar_name LIKE 'Office%' THEN 'Country'
            WHEN page_type_evar_name = 'Locations home' THEN 'Country'
            WHEN ((LOWER(site_section_2_evar_name) = 'global_locations' OR LOWER(site_section_2_evar_name) = 'global-locations') AND
                NOT LOWER(page_name) LIKE 'latest thinking:%'
                AND NOT LOWER(page_name) LIKE 'latest thinking -%'
                AND NOT LOWER(page_name) LIKE 'contact us%'
                AND NOT LOWER(page_name) LIKE 'people:%'
                AND NOT LOWER(page_name) LIKE 'people|%'
                AND NOT LOWER(page_name) LIKE 'careers - profile:%'
                AND NOT LOWER(page_name) LIKE '%our-people%'
                AND NOT LOWER(page_name) LIKE '%people%'
                AND NOT LOWER(page_name) LIKE '%latest-thinking%'
                AND NOT LOWER(page_name) LIKE '%profiles%'
                AND NOT LOWER(page_name) LIKE '%career-profiles%'
                AND NOT LOWER(page_name) LIKE '%careers-profiles%'
                AND NOT LOWER(page_name) LIKE '%recruiting-profiles%'
                AND NOT LOWER(page_name) LIKE '%operations-profiles%'
                AND NOT LOWER(page_name) LIKE '%intern-profiles%'
                AND NOT LOWER(page_name) LIKE '%bto_profiles%'
                AND NOT LOWER(page_name) LIKE '%contact-us%') THEN 'Country'
            WHEN (LOWER(page_name) LIKE 'people:%'
                OR LOWER(page_name) LIKE 'people|%'
                OR LOWER(page_name) LIKE 'careers-profile'
                OR LOWER(page_name) LIKE '%our-people%'
                OR LOWER(page_name) LIKE 'people') THEN 'People profiles'
            WHEN LOWER(site_section_2_evar_name) = 'careers' THEN 'Careers'
            WHEN LOWER(page_type_evar_name) = 'impact story'
                OR LOWER(page_evar_name) LIKE 'impact story|%'
                OR LOWER(page_name) LIKE 'impact story|%'
                OR sitecore_evar_id = 'A395887A-E90C-42AA-AF2C-0E18C379C64E' THEN 'Case Studies'
            WHEN (LOWER(page_name) LIKE 'about us%'
                OR LOWER(site_section_2_evar_name) = 'about-us'
                OR LOWER(page_type_evar_name) LIKE 'about us%'
                OR sitecore_evar_id = 'A395887A-E90C-42AA-AF2C-0E18C379C64E') THEN 'About us'
            WHEN LOWER(page_name) = 'search|search'
                OR sitecore_evar_id = 'B2494B39-15AC-4E9F-9534-1DD0F95D790E'
                OR LOWER(page_name) = 'page: search' THEN 'Search'
            ELSE ''
        END AS section
    FROM monthly_dotcom_summary_parquet
    WHERE LOWER(user_server) IN (
        'www.mckinsey.com', 'www.mckinsey.com.br',
        'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org'
    )
        AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
        AND (NOT post_evar88_ua_text IN (
            'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp',
            'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra'
        )
        OR post_evar88_ua_text IS NULL)
        AND TRY_CAST(traffic_date AS DATE) >= DATEADD(month, -2, DATE_TRUNC(month, CURRENT_DATE()))
        AND TRY_CAST(traffic_date AS DATE) < DATEADD(month, 0, DATE_TRUNC(month, CURRENT_DATE()))
) sub2
WHERE sub2.section <> ''
GROUP BY sub2.year_y, sub2.month_m, sub2.section, sub2.previous_page_evar_text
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
    CASE WHEN post_page_event = 0 AND (previous_page_evar_text = '' OR previous_page_evar_text IS NULL) THEN 1 ELSE 0 END AS direct_page_view,
    CASE WHEN post_page_event = 0 AND previous_page_evar_text = page_evar_name
            AND (previous_page_evar_text IS NOT NULL OR previous_page_evar_text <> '') THEN 1 ELSE 0 END AS refreshed_page_view,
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
          'www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de',
          'covid-tracker.mckinsey.com', 'www.mckinsey.org'
        )
    AND NOT LOWER(page_type_evar_name) IN ('article', 'article - about us')
    AND (
      NOT post_evar88_ua_text IN (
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
      OR post_evar88_ua_text IS NULL
    )
    AND TRY_CAST(traffic_date AS DATE) >= DATEADD(month, -2, DATE_TRUNC(month, CURRENT_DATE()))
    AND TRY_CAST(traffic_date AS DATE) < DATEADD(month, 0, DATE_TRUNC(month, CURRENT_DATE()))
) sub2
WHERE section <> ''
GROUP BY year_y, month_m, section, previous_page_evar_text
ORDER BY year_month DESC
