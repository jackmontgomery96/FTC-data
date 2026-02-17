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
      FROM our_people_data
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
          FROM web_practice
        ) a
        WHERE a.rn = 1
      ) p
      WHERE practice_slug <> ''
    ) t ON s.practice_slug = t.practice_slug
    GROUP BY s.profile_url, t.practice_name
  ),
  ap AS (
    SELECT
      dt,
      page_type_name,
      visitor_id,
      visits,
      post_page_event,
      practice_name,
      page_evar_name,
      CASE
        WHEN TRIM(LOWER(site_section_2_name)) IN ('mhi', 'mgi', 'bem') THEN TRIM(LOWER(site_section_2_name))
        WHEN TRIM(LOWER(site_section_2_name)) IN ('business-functions', 'industries', 'capabilities') THEN TRIM(LOWER(REPLACE(site_section_3_name, '%20', ' ')))
        WHEN TRIM(LOWER(site_section_2_name)) = 'solutions' THEN TRIM(LOWER(REPLACE(site_section_2_name, '%20', ' ')))
        WHEN TRIM(LOWER(site_section_2_name)) = 'insights' THEN TRIM(LOWER(REPLACE(site_section_3_name, '%20', ' ')))
      END AS practice_slug,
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
      END AS "TRAFFIC_TYPE_PRACTICE",
      url,
      pagetime
    FROM article_practice_summary
    WHERE LOWER(site_section_2_name) <> 'alumni'
      AND exclude_hit = 0
      AND NOT (hit_source IN (5, 7, 8, 9))
  ),
  article_practice AS (
    SELECT
      a.dt,
      CASE
        WHEN (NOT LOWER(a.page_type_name) LIKE 'profil%' AND p.practice_name IS NOT NULL) THEN p.practice_name
        WHEN (LOWER(a.page_type_name) LIKE 'profil%' AND e.practice_name IS NOT NULL) THEN e.practice_name
      END AS practice_name,
      a.url,
      a.post_page_event,
      a.visitor_id,
      a.visits,
      a.pagetime AS pageTime,
      a.page_type_name,
      a.TRAFFIC_TYPE_PRACTICE,
      a.page_evar_name
    FROM ap a
    LEFT JOIN practice_reference p
      ON a.practice_slug = p.practice_slug
    LEFT JOIN profile_practice e
      ON a.url = e.profile_url AND a.practice_name = e.practice_name
  )
SELECT
  a.dt AS traffic_date,
  a.practice_name,
  a.url AS url_text,
  CASE
    WHEN LOWER(b.Page_Type) IN ('blog post', 'blog post - about us', 'blog post - practices industries', 'blog post - practices capabilities', 'blog post - office', 'blog post - featured insights', 'blog post - careers')
      THEN 'Blog Post'
    ELSE b.Page_Type
  END AS page_type,
  c.TRAFFIC_TYPE_PRACTICE AS practice_traffic_type,
  d.Page_Name,
  a.Page_Views AS page_view_count,
  a.Unique_Visitors AS visitor_count,
  a.Visits AS visit_count,
  a.Total_Time_Spent AS total_time_spent_count
FROM (
  SELECT
    dt,
    practice_name,
    url,
    SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS Page_Views,
    COUNT(DISTINCT visitor_id) AS Unique_Visitors,
    COUNT(DISTINCT visits) AS Visits,
    SUM(CAST(pageTime AS BIGINT)) AS Total_Time_Spent
  FROM article_practice
  WHERE practice_name <> ''
    AND practice_name IS NOT NULL
    AND url <> ''
    AND url IS NOT NULL
  GROUP BY dt, practice_name, url
) a
LEFT JOIN (
  SELECT *
  FROM (
    SELECT
      ac.*,
      ROW_NUMBER() OVER (PARTITION BY dedupeKey ORDER BY "Page Views" DESC) AS RK1
    FROM (
      SELECT
        dt,
        practice_name,
        url,
        page_type_name AS Page_Type,
        CONCAT(dt, practice_name, url) AS dedupeKey,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS "Page Views"
      FROM article_practice
      WHERE practice_name <> ''
        AND practice_name IS NOT NULL
        AND url <> ''
        AND url IS NOT NULL
      GROUP BY dt, practice_name, url, page_type_name
    ) ac
  )
  WHERE RK1 = 1
) b
  ON a.dt = b.dt AND a.practice_name = b.practice_name AND a.url = b.url
LEFT JOIN (
  SELECT *
  FROM (
    SELECT
      ac.*,
      ROW_NUMBER() OVER (PARTITION BY dedupeKey ORDER BY "Page Views" DESC) AS RK1
    FROM (
      SELECT
        dt,
        practice_name,
        url,
        TRAFFIC_TYPE_PRACTICE,
        CONCAT(dt, practice_name, url) AS dedupeKey,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS "Page Views"
      FROM article_practice
      WHERE practice_name <> ''
        AND practice_name IS NOT NULL
        AND url <> ''
        AND url IS NOT NULL
      GROUP BY dt, practice_name, url, TRAFFIC_TYPE_PRACTICE
    ) ac
  )
  WHERE RK1 = 1
) c
  ON a.dt = c.dt AND a.practice_name = c.practice_name AND a.url = c.url
LEFT JOIN (
  SELECT *
  FROM (
    SELECT
      ac.*,
      ROW_NUMBER() OVER (PARTITION BY dedupeKey ORDER BY "Page Views" DESC) AS RK1
    FROM (
      SELECT
        dt,
        practice_name,
        url,
        page_evar_name AS Page_Name,
        CONCAT(dt, practice_name, url) AS dedupeKey,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS "Page Views"
      FROM article_practice
      WHERE practice_name <> ''
        AND practice_name IS NOT NULL
        AND url <> ''
        AND url IS NOT NULL
      GROUP BY dt, practice_name, url, page_evar_name
    ) ac
  )
  WHERE RK1 = 1
) d
  ON a.dt = d.dt AND a.practice_name = d.practice_name AND a.url = d.url
