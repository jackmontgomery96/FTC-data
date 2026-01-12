{{ config(materialized='view') }}

(
    SELECT DISTINCT
         practice_name,
         practice_slug
    FROM (
        SELECT *,
            ROW_NUMBER() OVER (PARTITION BY practice_slug ORDER BY practice_id DESC) AS rn
        FROM web_practice
    ) a
    WHERE practice_slug <> ''
      AND a.rn = 1
),
profile_practice AS (
    SELECT s.profile_url, t.practice_name
    FROM (
        SELECT practice_slug, profile_url
        FROM our_people_data
        WHERE practice_slug <> ''
        GROUP BY practice_slug, profile_url
    ) s
    INNER JOIN (
        SELECT DISTINCT  practice_name,  practice_slug
        FROM (
            SELECT *
            FROM (
                SELECT *,
                    ROW_NUMBER() OVER (PARTITION BY practice_slug ORDER BY practice_id DESC) AS rn
                FROM web_practice
            ) a
            WHERE a.rn = 1
        ) p
        WHERE practice_slug <> ''
    ) t ON s.practice_slug = t.practice_slug
    GROUP BY s.profile_url, t.practice_name
),
article_practice AS (
    SELECT
        dt,
        page_type_name,
        country,
        visitor_ID,
        visits,
        contact_us_start_event_indicator,
        contact_us_complete_event_indicator,
        social_media_clicks_event_indicator,
        currency_type_code,
        post_page_event,
        last_touch_marketing_channel_name,
        practice_name,
        CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS page_view,
        CASE
            WHEN TRIM(LOWER(site_section_2_name)) IN ('mhi', 'mgi', 'bem') THEN TRIM(LOWER(site_section_2_name))
            WHEN TRIM(LOWER(site_section_2_name)) IN ('business-functions', 'industries', 'capabilities') THEN TRIM(LOWER(REPLACE(site_section_3_name, '%20', ' ')))
            WHEN TRIM(LOWER(site_section_2_name)) = 'solutions' THEN TRIM(LOWER(REPLACE(site_section_2_name, '%20', ' ')))
            WHEN TRIM(LOWER(site_section_2_name)) = 'insights' THEN TRIM(LOWER(REPLACE(site_section_3_name, '%20', ' ')))
        END AS practice_slug,
        CASE
            WHEN page_type_name = 'Profile' THEN 'People'
            WHEN page_type_name = 'Practice our people' THEN 'People'
            WHEN page_type_name IN ('Article', 'Article - About Us', 'Book', 'Book - Practices Capabilities', 'Book - MGI', 'Book - Office', 'Book - Practices Industries', 'Book - Featured Insights', 'Collection', 'Issue', 'Practice our insights', 'Practice insights topic') THEN 'Knowledge'
            WHEN LOWER(page_type_name) IN ('blog post', 'blog post - about us', 'blog post - practices industries', 'blog post - practices capabilities', 'blog post - office', 'blog post - featured insights', 'blog post - careers') THEN 'Knowledge'
            ELSE 'Marcomm'
        END AS "Traffic Type Practice",
        url,
        pagetime
    FROM article_practice_summary
    WHERE LOWER(site_section_2_name) <> 'alumni'
      AND exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
)
SELECT
    dt AS traffic_date,
    practice_name,
    country AS country_name,
    last_touch_marketing_channel_name AS last_touch_channel_name,
    CASE
        WHEN LOWER(Page_Type_name) IN (
            'blog post', 'blog post - about us', 'blog post - practices industries',
            'blog post - practices capabilities', 'blog post - office',
            'blog post - featured insights', 'blog post - careers'
        ) THEN 'Blog Post' ELSE Page_Type_name
    END AS Page_Type,
    "Traffic Type Practice" AS practice_traffic_type,
    SUM(page_view) AS page_view_count,
    COUNT(DISTINCT visitor_ID) AS visitor_count,
    COUNT(DISTINCT visits) AS visit_count,
    SUM(CAST(pagetime AS BIGINT)) AS total_time_spent_count,
    SUM(contact_us_start_event_indicator) AS contact_us_start_count,
    SUM(contact_us_complete_event_indicator) AS contact_us_complete_count,
    SUM(social_media_clicks_event_indicator) AS social_media_channel_click_count
FROM (
    SELECT
        a.dt,
        CASE
            WHEN NOT (LOWER(a.page_type_name) LIKE 'profil%') AND p.practice_name IS NOT NULL THEN p.practice_name
            WHEN (LOWER(a.page_type_name) LIKE 'profil%') AND e.practice_name IS NOT NULL THEN e.practice_name
        END AS practice_name,
        a.country,
        a.last_touch_marketing_channel_name,
        a.page_type_name AS Page_Type_name,
        a."Traffic Type Practice",
        a.post_page_event,
        a.visitor_ID,
        a.visits,
        a.page_view,
        a.contact_us_start_event_indicator,
        a.contact_us_complete_event_indicator,
        a.social_media_clicks_event_indicator,
        a.currency_type_code,
        a.pagetime
    FROM article_practice a
        LEFT JOIN practice_reference p ON a.practice_slug = p.practice_slug
        LEFT JOIN profile_practice e ON a.url = e.profile_url AND a.practice_name = e.practice_name
) ap
WHERE ap.practice_name <> ''
  AND ap.practice_name IS NOT NULL
  AND ap.currency_type_code = 'USD'
GROUP BY dt, ap.practice_name, Page_Type_name, "Traffic Type Practice", country, last_touch_marketing_channel_name;