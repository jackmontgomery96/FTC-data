{{ config(materialized='view') }}

WITH practice_reference AS (
    SELECT DISTINCT
      practice_name,
      practice_slug
    FROM (
      SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY practice_slug ORDER BY practice_id DESC) AS rn
      FROM web_practice
    ) a
    WHERE (practice_slug <> '' AND a.rn = 1)
  ),
  profile_practice AS (
    SELECT
      s.profile_url,
      t.practice_name
    FROM (
      SELECT
        practice_slug,
        profile_url
      FROM {{ ref('our_people_data') }}
      WHERE practice_slug <> ''
      GROUP BY practice_slug, profile_url
    ) s
    INNER JOIN (
      SELECT DISTINCT
        practice_name,
        practice_slug
      FROM (
        SELECT *
        FROM (
          SELECT
            *,
            ROW_NUMBER() OVER (PARTITION BY practice_slug ORDER BY practice_id DESC) AS rn
          FROM {{ ref('web_practice') }}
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
      CASE
        WHEN TRIM(LOWER(site_section_2_name)) IN ('mhi', 'mgi', 'bem') THEN TRIM(LOWER(site_section_2_name))
        WHEN TRIM(LOWER(site_section_2_name)) IN ('business-functions', 'industries', 'capabilities') THEN TRIM(LOWER(REPLACE(site_section_3_name, '%20', ' ')))
        WHEN TRIM(LOWER(site_section_2_name)) = 'solutions' THEN TRIM(LOWER(REPLACE(site_section_2_name, '%20', ' ')))
        WHEN TRIM(LOWER(site_section_2_name)) = 'insights' THEN TRIM(LOWER(REPLACE(site_section_3_name, '%20', ' ')))
      END AS practice_slug,
      CASE WHEN disrupter_click_event_indicator IS NULL THEN 0 ELSE disrupter_click_event_indicator END AS Disruptor_Clicks,
      post_page_event,
      visitor_id,
      visits,
      download_event_indicator,
      print_event_indicator,
      most_popular_clicks_event_indicator,
      related_content_clicks_event_indicator,
      social_media_shares_event_indicator,
      email_a_colleague_event_indicator,
      contact_us_start_event_indicator,
      contact_us_complete_event_indicator,
      social_media_clicks_event_indicator,
      scroll_milestone_event_indicator,
      pageTime,
      url,
      practice_name,
      page_type_name,
      CASE
        WHEN page_type_name = 'Profile' THEN 'People'
        WHEN page_type_name = 'Practice our people' THEN 'People'
        WHEN page_type_name IN ('Article', 'Article - About Us') THEN 'Knowledge'
        WHEN page_type_name IN ('Book', 'Book - Practices Capabilities', 'Book - MGI', 'Book - Office', 'Book - Practices Industries', 'Book - Featured Insights') THEN 'Knowledge'
        WHEN page_type_name = 'Collection' THEN 'Knowledge'
        WHEN page_type_name = 'Issue' THEN 'Knowledge'
        WHEN page_type_name = 'Practice our insights' THEN 'Knowledge'
        WHEN page_type_name = 'Practice insights topic' THEN 'Knowledge'
        WHEN LOWER(page_type_name) IN ('blog post', 'blog post - about us', 'blog post - practices industries', 'blog post - practices capabilities', 'blog post - office', 'blog post - featured insights', 'blog post - careers') THEN 'Knowledge'
        ELSE 'Marcomm'
      END AS "Traffic Type Practice",
      currency_type_code
    FROM article_practice_summary
    WHERE LOWER(site_section_2_name) <> 'alumni'
      AND exclude_hit = 0
      AND NOT (hit_source IN (5, 7, 8, 9))
  )
SELECT
  TO_DATE(dt) AS traffic_date,
  practice_name,
  SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count,
  COUNT(DISTINCT visitor_id) AS visitor_count,
  COUNT(DISTINCT visits) AS visit_count,
  SUM(download_event_indicator) AS download_count,
  SUM(print_event_indicator) AS print_count,
  SUM(most_popular_clicks_event_indicator) AS most_popular_click_count,
  SUM(related_content_clicks_event_indicator) AS related_content_click_count,
  SUM(Disruptor_Clicks) AS disruptor_click_count,
  SUM(social_media_shares_event_indicator) AS social_share_count,
  SUM(email_a_colleague_event_indicator) AS email_start_count,
  SUM(contact_us_start_event_indicator) AS contact_us_start_count,
  SUM(contact_us_complete_event_indicator) AS contact_us_complete_count,
  SUM(social_media_clicks_event_indicator) AS social_media_channel_click_count,
  SUM(scroll_milestone_event_indicator) AS scroll_milestone_count,
  SUM(pageTime) AS total_time_spent_count,
  COUNT(DISTINCT CASE WHEN "Traffic Type Practice" = 'Knowledge' THEN visits ELSE NULL END) AS knowledge_visit_count,
  COUNT(DISTINCT CASE WHEN "Traffic Type Practice" = 'Marcomm' THEN visits ELSE NULL END) AS marcomm_visit_count,
  COUNT(DISTINCT CASE WHEN "Traffic Type Practice" = 'People' THEN visits ELSE NULL END) AS people_visit_count,
  SUM(CASE WHEN "Traffic Type Practice" = 'Knowledge' AND post_page_event = 0 THEN 1 ELSE 0 END) AS knowledge_page_view_count,
  SUM(CASE WHEN "Traffic Type Practice" = 'Marcomm' AND post_page_event = 0 THEN 1 ELSE 0 END) AS marcomm_page_view_count,
  SUM(CASE WHEN "Traffic Type Practice" = 'People' AND post_page_event = 0 THEN 1 ELSE 0 END) AS people_view_count
FROM (
  SELECT
    a.dt,
    CASE
      WHEN (NOT LOWER(a.page_type_name) LIKE 'profil%' AND p.practice_name IS NOT NULL) THEN p.practice_name
      WHEN (LOWER(a.page_type_name) LIKE 'profil%' AND e.practice_name IS NOT NULL) THEN e.practice_name
    END AS practice_name,
    a.Disruptor_Clicks,
    a.post_page_event,
    a.visitor_id,
    a.visits,
    a.download_event_indicator,
    a.print_event_indicator,
    a.most_popular_clicks_event_indicator,
    a.related_content_clicks_event_indicator,
    a.social_media_shares_event_indicator,
    a.email_a_colleague_event_indicator,
    a.contact_us_start_event_indicator,
    a.contact_us_complete_event_indicator,
    a.social_media_clicks_event_indicator,
    a.scroll_milestone_event_indicator,
    a.pageTime,
    a."Traffic Type Practice",
    a.currency_type_code
  FROM article_practice a
  LEFT JOIN practice_reference p
    ON a.practice_slug = p.practice_slug
  LEFT JOIN profile_practice e
    ON a.url = e.profile_url AND a.practice_name = e.practice_name
) ap
WHERE ap.practice_name <> ''
  AND ap.practice_name IS NOT NULL
  AND currency_type_code = 'USD'
GROUP BY dt, ap.practice_name
