{{ config(materialized='view') }}

WITH operating_system AS (
  SELECT DISTINCT
    operating_systems_id,
    CASE
      WHEN (operating_systems_name LIKE 'iOS%' OR operating_systems_name LIKE 'iPad%' OR LOWER(operating_systems_name) LIKE 'mac%') THEN 'iOS'
      WHEN operating_systems_name LIKE 'Android%' THEN 'Android'
      ELSE 'Others'
    END AS operating_system_name
  FROM app_operating_systems
),

app_guest_pagetime AS (
  SELECT
    wl.dt,
    wl.visitor_id,
    wl.operating_system,
    wl.screen_type,
    SUM(
      CASE
        WHEN wr.ts_num IS NULL OR wl.ts_num IS NULL THEN 0
        ELSE (wr.ts_num - wl.ts_num)
      END
    ) AS guest_pageTime
  FROM (
    SELECT
      SUBSTR(a.report_suite_time,1,10) AS dt,
      a.visits,
      a.visitor_id,
      a.operating_system,
      CASE
        WHEN a.screen_name_evar_text LIKE 'home0' THEN 'Explore'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'topics' THEN 'Topics'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'search' OR LOWER(a.screen_name_evar_text) LIKE 'searchresults' THEN 'Search'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'saved' THEN 'Saved'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'foryou' THEN 'Foryou'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'multimedia:videos%' THEN 'Media(Video)'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'multimedia:podcast%' THEN 'Media(Podcast)'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'category%' THEN 'Section Feed'
        WHEN (
          (b.sitecore_id IS NOT NULL AND a.article_view_event_indicator = 1)
          OR (
            (LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog%' AND NOT LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog author%' AND NOT LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog date%')
            OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'global theme%'
            OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'collection%'
            OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'practice our insights%'
            OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'featured insights%'
            -- include additional patterns as needed
          )
        ) THEN 'Insights'
        ELSE 'Others'
      END AS screen_type,
      ROW_NUMBER() OVER (
        PARTITION BY a.visits
        ORDER BY
          -- match Athena ordering: numeric ts when strictly numeric else NULL; enforce NULLS LAST
          CASE WHEN REGEXP_LIKE(CAST(a.post_customer_hit_time AS VARCHAR), '^[0-9]+$') THEN TO_NUMBER(a.post_customer_hit_time) ELSE NULL END NULLS LAST,
          COALESCE(TRY_TO_NUMBER(a.hitid_high), 0) ASC,
          COALESCE(TRY_TO_NUMBER(a.hitid_low), 0) ASC
      ) AS visit_hit_rk,
      CASE WHEN a.post_customer_hit_time IS NULL OR NOT REGEXP_LIKE(CAST(a.post_customer_hit_time AS VARCHAR), '^[0-9]+$')
           THEN NULL ELSE TO_NUMBER(a.post_customer_hit_time) END AS ts_num,
      a.post_customer_hit_time
    FROM app_hit_data a
    LEFT JOIN article_info b
      ON REPLACE(REPLACE(a.sitecore_prop_id,'{',''),'}','') = b.sitecore_id
    WHERE a.exclude_hit = 0
      AND (TRY_TO_NUMBER(a.hit_source) IS NULL OR TRY_TO_NUMBER(a.hit_source) NOT IN (5,7,8,9))
      AND SUBSTR(a.report_suite_time,1,10) >= '2024-01-01'
      AND a.ps_prop_id = 0
  ) wl
  LEFT JOIN (
    SELECT
      SUBSTR(a.report_suite_time,1,10) AS dt,
      ROW_NUMBER() OVER (
        PARTITION BY a.visits
        ORDER BY
          CASE WHEN REGEXP_LIKE(CAST(a.post_customer_hit_time AS VARCHAR), '^[0-9]+$') THEN TO_NUMBER(a.post_customer_hit_time) ELSE NULL END NULLS LAST,
          COALESCE(TRY_TO_NUMBER(a.hitid_high), 0) ASC,
          COALESCE(TRY_TO_NUMBER(a.hitid_low), 0) ASC
      ) AS visit_hit_rk,
      CASE WHEN a.post_customer_hit_time IS NULL OR NOT REGEXP_LIKE(CAST(a.post_customer_hit_time AS VARCHAR), '^[0-9]+$')
           THEN NULL ELSE TO_NUMBER(a.post_customer_hit_time) END AS ts_num,
      a.post_customer_hit_time,
      a.visits,
      a.visitor_id,
      a.operating_system,
      CASE
        WHEN a.screen_name_evar_text LIKE 'home0' THEN 'Explore'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'topics' THEN 'Topics'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'search' OR LOWER(a.screen_name_evar_text) LIKE 'searchresults' THEN 'Search'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'saved' THEN 'Saved'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'foryou' THEN 'Foryou'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'multimedia:videos%' THEN 'Media(Video)'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'multimedia:podcast%' THEN 'Media(Podcast)'
        WHEN LOWER(a.screen_name_evar_text) LIKE 'category%' THEN 'Section Feed'
        WHEN (
          (b.sitecore_id IS NOT NULL AND a.article_view_event_indicator = 1)
          OR (
            (LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog%' AND NOT LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog author%' AND NOT LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog date%')
            OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'global theme%'
            OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'collection%'
            OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'practice our insights%'
            OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'featured insights%'
          )
        ) THEN 'Insights'
        ELSE 'Others'
      END AS screen_type
    FROM app_hit_data a
    LEFT JOIN article_info b
      ON REPLACE(REPLACE(a.sitecore_prop_id,'{',''),'}','') = b.sitecore_id
    WHERE a.exclude_hit = 0
      AND (TRY_TO_NUMBER(a.hit_source) IS NULL OR TRY_TO_NUMBER(a.hit_source) NOT IN (5,7,8,9))
      AND SUBSTR(a.report_suite_time,1,10) >= '2024-01-01'
      AND a.ps_prop_id = 0
  ) wr
    ON wl.visits = wr.visits
   AND wl.dt = wr.dt
   AND wl.visit_hit_rk = wr.visit_hit_rk - 1
  GROUP BY wl.dt, wl.visitor_id, wl.operating_system, wl.screen_type
)

SELECT
  dt,
  visitor_id,
  screen_type,
  b.operating_system_name AS operating_system_name,
  SUM(guest_pageTime) AS guest_pageTime
FROM app_guest_pagetime a
LEFT JOIN operating_system b
  ON a.operating_system = b.operating_systems_id
GROUP BY dt, visitor_id, screen_type, b.operating_system_name
ORDER BY dt, visitor_id, screen_type
