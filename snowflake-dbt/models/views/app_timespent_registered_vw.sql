{{ config(materialized='view') }}

WITH
  operating_system AS (
    SELECT DISTINCT
      operating_systems_id,
      CASE
        WHEN LOWER(TRIM(operating_systems_name)) LIKE 'ios%'    THEN 'iOS'
        WHEN LOWER(TRIM(operating_systems_name)) LIKE 'ipad%'   THEN 'iOS'
        WHEN LOWER(TRIM(operating_systems_name)) LIKE 'mac%'    THEN 'iOS'
        WHEN LOWER(TRIM(operating_systems_name)) LIKE 'android%' THEN 'Android'
        WHEN operating_systems_name IS NULL OR TRIM(operating_systems_name) IN ('', ' ') THEN 'Others'
        ELSE 'Others'
      END AS Operating_system_name
    FROM app_operating_systems
  ),

  /* Registered page time: rank by visits ONLY, deterministic tie-breaker, integer arithmetic */
  app_registered_pagetime AS (
    SELECT DISTINCT
      wl.dt,
      wl.visitor_id,
      wl.operating_system,
      wl.Screen_type,
      SUM(
        CASE
          WHEN wr.post_ts IS NULL THEN 0
          ELSE wr.post_ts - wl.post_ts
        END
      ) AS Registered_pageTime
    FROM (
      SELECT
        SUBSTR(a.report_suite_time, 1, 10) AS dt,
        a.visits,
        a.visitor_id,
        a.operating_system,
        /* Screen_type bucketing mirrors Athena logic with article_info join */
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
              (LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog%' AND
               NOT LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog author%' AND
               NOT LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog date%')
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'global theme%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'collection%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'practice our insights%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'featured insights%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog post - featured insights%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog post - practices capabilities%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'mgi page%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog page - featured insights%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'mq page%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'book - featured insights%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog post - practices industries%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'report%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'practice insights topic%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'article - about us%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'book - practices capabilities%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'issue%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog page - practices capabilities%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'podcast%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog page - practices industries%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'book%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'office our insights%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'book - practices industries%'
            )
          )
          THEN 'Insights'
          ELSE 'Others'
        END AS Screen_type,
        /* Integer timestamp: safe parse like Athena using TRY_TO_NUMBER on trimmed string */
        CAST(TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(a.post_customer_hit_time)), '')) AS NUMBER(38,0)) AS post_ts,
        /* Deterministic ROW_NUMBER: timestamp ascending, NULLS LAST, then MD5 tie-breaker */
        ROW_NUMBER() OVER (
          PARTITION BY a.visits
          ORDER BY
            CAST(TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(a.post_customer_hit_time)), '')) AS NUMBER(38,0)) ASC NULLS LAST,
            MD5(
              COALESCE(TO_VARCHAR(a.visits), '') || '|' ||
              COALESCE(TO_VARCHAR(a.visitor_id), '') || '|' ||
              COALESCE(TO_VARCHAR(a.operating_system), '') || '|' ||
              COALESCE(SUBSTR(a.report_suite_time, 1, 10), '') || '|' ||
              COALESCE(TO_VARCHAR(a.screen_name_evar_text), '') || '|' ||
              COALESCE(TO_VARCHAR(a.post_customer_hit_time), '') || '|' ||
              COALESCE(TO_VARCHAR(a.hitid_high), '') || '|' ||
              COALESCE(TO_VARCHAR(a.hitid_low), '')
            ) ASC
        ) AS visit_hit_rk
      FROM app_hit_data a
      LEFT JOIN article_info b
        ON REPLACE(REPLACE(a.sitecore_prop_id, '{'), '}') = b.sitecore_id
      WHERE a.exclude_hit = 0
        AND SUBSTR(a.report_suite_time, 1, 10) >= '2024-01-01'
        AND (TO_VARCHAR(a.hit_source) NOT IN ('5','7','8','9') OR a.hit_source IS NULL)
        AND "PS_PROP_ID" <> 0
    ) wl
    LEFT JOIN (
      SELECT
        SUBSTR(a.report_suite_time, 1, 10) AS dt,
        /* Deterministic ROW_NUMBER mirroring wl */
        ROW_NUMBER() OVER (
          PARTITION BY a.visits
          ORDER BY
            CAST(TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(a.post_customer_hit_time)), '')) AS NUMBER(38,0)) ASC NULLS LAST,
            MD5(
              COALESCE(TO_VARCHAR(a.visits), '') || '|' ||
              COALESCE(TO_VARCHAR(a.visitor_id), '') || '|' ||
              COALESCE(TO_VARCHAR(a.operating_system), '') || '|' ||
              COALESCE(SUBSTR(a.report_suite_time, 1, 10), '') || '|' ||
              COALESCE(TO_VARCHAR(a.screen_name_evar_text), '') || '|' ||
              COALESCE(TO_VARCHAR(a.post_customer_hit_time), '') || '|' ||
              COALESCE(TO_VARCHAR(a.hitid_high), '') || '|' ||
              COALESCE(TO_VARCHAR(a.hitid_low), '')
            ) ASC
        ) AS visit_hit_rk,
        CAST(TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(a.post_customer_hit_time)), '')) AS NUMBER(38,0)) AS post_ts,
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
              (LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog%' AND
               NOT LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog author%' AND
               NOT LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog date%')
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'global theme%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'collection%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'practice our insights%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'featured insights%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog post - featured insights%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog post - practices capabilities%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'mgi page%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog page - featured insights%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'mq page%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'book - featured insights%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog post - practices industries%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'report%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'practice insights topic%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'article - about us%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'book - practices capabilities%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'issue%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog page - practices capabilities%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'podcast%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'blog page - practices industries%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'book%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'office our insights%'
              OR LOWER(TRIM(a.screen_name_evar_text)) LIKE 'book - practices industries%'
            )
          )
          THEN 'Insights'
          ELSE 'Others'
        END AS Screen_type
      FROM app_hit_data a
      LEFT JOIN article_info b
        ON REPLACE(REPLACE(a.sitecore_prop_id, '{'), '}') = b.sitecore_id
      WHERE a.exclude_hit = 0
        AND SUBSTR(a.report_suite_time, 1, 10) >= '2024-01-01'
        AND (TO_VARCHAR(a.hit_source) NOT IN ('5','7','8','9') OR a.hit_source IS NULL)
        AND "PS_PROP_ID" <> 0
    ) wr
      ON wl.visits = wr.visits
     AND wl.dt = wr.dt
     AND wl.visit_hit_rk = wr.visit_hit_rk - 1
    GROUP BY wl.dt, wl.visitor_id, wl.operating_system, wl.Screen_type
  )

SELECT
  a.dt,
  a.visitor_id,
  a.Screen_type,
  b.Operating_system_name,
  SUM(a.Registered_pageTime) AS Registered_pageTime
FROM app_registered_pagetime a
LEFT JOIN operating_system b
  ON a.operating_system = b.operating_systems_id
GROUP BY a.dt, a.visitor_id, a.Screen_type, b.Operating_system_name
ORDER BY a.dt ASC, a.visitor_id ASC, a.Screen_type ASC
