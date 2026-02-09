{{ config(materialized='view') }}

(
    SELECT
        CAST(week_start_date AS DATE) AS week_start_date,
        sitecore_id,
        visitor_id,
        page_view,
        page_time,
        scroll_30_percent_indicator,
        LOWER(TRIM(site_section_2_evar_name)) AS site_section_2_evar_name_norm
    FROM weekly_dotcom_summary_parquet
    WHERE
        LOWER(user_server) IN (
            'www.mckinsey.com',
            'www.mckinsey.com.br',
            'www.mckinsey.de',
            'covid-tracker.mckinsey.com',
            'www.mckinsey.org'
        )
        AND article_flag_indicator = 'Y'
        AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
        AND (
              post_evar88_ua_text IS NULL
              OR post_evar88_ua_text NOT IN (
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
        AND CAST(week_start_date AS DATE) BETWEEN
            DATEADD(day, -15, DATE_TRUNC(week, CURRENT_DATE()))
            AND DATEADD(day, -8, DATE_TRUNC(week, CURRENT_DATE()))
),
-- Aggregated all-visitor metrics (page views & distinct visitors)
v AS (
    SELECT
        week_start_date,
        sitecore_id,
        COUNT(DISTINCT visitor_id) AS total_visitor_count,
        SUM(page_view)          AS total_page_view
    FROM base
    GROUP BY week_start_date, sitecore_id
),
-- Distinct visitor rows (one per visitor/week/site) for time aggregation
visitor_level AS (
    SELECT DISTINCT
        week_start_date,
        sitecore_id,
        visitor_id,
        page_time
    FROM base
),
-- Visitors who scrolled (>=30%) at least once
scroll_visitors AS (
    SELECT DISTINCT
        week_start_date,
        sitecore_id,
        visitor_id
    FROM base
    WHERE scroll_30_percent_indicator = 1
),
-- Visitor-level scroll/time metrics (restrict visitors to those who scrolled)
c AS (
    SELECT
        vl.week_start_date,
        vl.sitecore_id,
        COUNT(DISTINCT vl.visitor_id) AS visitor_level_scroll_visitor_count,
        SUM(vl.page_time)             AS visitor_level_total_time_spent
    FROM visitor_level vl
    INNER JOIN scroll_visitors sv
        ON sv.week_start_date = vl.week_start_date
       AND sv.sitecore_id     = vl.sitecore_id
       AND sv.visitor_id      = vl.visitor_id
    GROUP BY vl.week_start_date, vl.sitecore_id
),
-- Hit-level scroll metrics (each qualifying scroll hit)
d AS (
    SELECT
        week_start_date,
        sitecore_id,
        COUNT(DISTINCT visitor_id) AS hit_level_scroll_visitor_count,
        SUM(page_time)             AS hit_level_total_time_spent
    FROM base
    WHERE scroll_30_percent_indicator = 1
    GROUP BY week_start_date, sitecore_id
)
SELECT
    c.week_start_date,
    c.sitecore_id,
    v.total_visitor_count,
    v.total_page_view,
    c.visitor_level_scroll_visitor_count,
    c.visitor_level_total_time_spent,
    d.hit_level_scroll_visitor_count,
    d.hit_level_total_time_spent
FROM v
LEFT JOIN c
  ON c.sitecore_id = v.sitecore_id
 AND c.week_start_date = v.week_start_date
LEFT JOIN d
  ON d.sitecore_id = v.sitecore_id
 AND d.week_start_date = v.week_start_date
