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

  /* Total time: rank by visits ONLY (legacy Athena semantics), integer arithmetic,
     deterministic tiebreaker to ensure identical pairing for ties. */
  app_total_pagetime AS (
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
      ) AS Total_pageTime
    FROM (
      SELECT
        SUBSTR(report_suite_time, 1, 10) AS dt,
        visits,
        visitor_id,
        operating_system,
        CASE
          WHEN screen_name_evar_text LIKE 'home0' THEN 'Explore'
          WHEN LOWER(screen_name_evar_text) LIKE 'topics' THEN 'Topics'
          WHEN LOWER(screen_name_evar_text) LIKE 'search' OR LOWER(screen_name_evar_text) LIKE 'searchresults' THEN 'Search'
          WHEN LOWER(screen_name_evar_text) LIKE 'saved' THEN 'Saved'
          WHEN LOWER(screen_name_evar_text) LIKE 'foryou' THEN 'Foryou'
          WHEN LOWER(screen_name_evar_text) LIKE 'multimedia:videos%' THEN 'Media(Video)'
          WHEN LOWER(screen_name_evar_text) LIKE 'multimedia:podcast%' THEN 'Media(Podcast)'
          WHEN LOWER(screen_name_evar_text) LIKE 'category%' THEN 'Section Feed'
          WHEN (
            NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog author%' AND
            NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog date%'
          ) OR LOWER(TRIM(screen_name_evar_text)) LIKE 'global theme%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'collection%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'practice our insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - practices capabilities%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'mgi page%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'mq page%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book - featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - practices industries%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'report%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'practice insights topic%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'article - about us%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book - practices capabilities%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'issue%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - practices capabilities%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'podcast%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - practices industries%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'office our insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book - practices industries%'
          THEN 'Insights'
          ELSE 'Others'
        END AS Screen_type,
        ROW_NUMBER() OVER (
          PARTITION BY visits
          ORDER BY
            CAST(TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(post_customer_hit_time)), '')) AS NUMBER(38,0)) ASC NULLS LAST,
            MD5(
              COALESCE(TO_VARCHAR(visits), '') || '|' ||
              COALESCE(TO_VARCHAR(visitor_id), '') || '|' ||
              COALESCE(TO_VARCHAR(operating_system), '') || '|' ||
              COALESCE(SUBSTR(report_suite_time, 1, 10), '') || '|' ||
              COALESCE(TO_VARCHAR(screen_name_evar_text), '') || '|' ||
              COALESCE(TO_VARCHAR(post_customer_hit_time), '') || '|' ||
              COALESCE(TO_VARCHAR(hitid_high), '') || '|' ||
              COALESCE(TO_VARCHAR(hitid_low), '')
            ) ASC
        ) AS visit_hit_rk,
        CAST(TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(post_customer_hit_time)), '')) AS NUMBER(38,0)) AS post_ts
      FROM app_hit_data
      WHERE exclude_hit = 0
        AND SUBSTR(report_suite_time, 1, 10) >= '2024-01-01'
        /* Include NULL hit_source to mirror Athena NOT IN behavior */
        AND (TO_VARCHAR(hit_source) NOT IN ('5','7','8','9') OR hit_source IS NULL)
    ) wl
    LEFT JOIN (
      SELECT
        SUBSTR(report_suite_time, 1, 10) AS dt,
        ROW_NUMBER() OVER (
          PARTITION BY visits
          ORDER BY
            CAST(TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(post_customer_hit_time)), '')) AS NUMBER(38,0)) ASC NULLS LAST,
            MD5(
              COALESCE(TO_VARCHAR(visits), '') || '|' ||
              COALESCE(TO_VARCHAR(visitor_id), '') || '|' ||
              COALESCE(TO_VARCHAR(operating_system), '') || '|' ||
              COALESCE(SUBSTR(report_suite_time, 1, 10), '') || '|' ||
              COALESCE(TO_VARCHAR(screen_name_evar_text), '') || '|' ||
              COALESCE(TO_VARCHAR(post_customer_hit_time), '') || '|' ||
              COALESCE(TO_VARCHAR(hitid_high), '') || '|' ||
              COALESCE(TO_VARCHAR(hitid_low), '')
            ) ASC
        ) AS visit_hit_rk,
        CAST(TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(post_customer_hit_time)), '')) AS NUMBER(38,0)) AS post_ts,
        visits,
        visitor_id,
        operating_system,
        CASE
          WHEN screen_name_evar_text LIKE 'home0' THEN 'Explore'
          WHEN LOWER(screen_name_evar_text) LIKE 'topics' THEN 'Topics'
          WHEN LOWER(screen_name_evar_text) LIKE 'search' OR LOWER(screen_name_evar_text) LIKE 'searchresults' THEN 'Search'
          WHEN LOWER(screen_name_evar_text) LIKE 'saved' THEN 'Saved'
          WHEN LOWER(screen_name_evar_text) LIKE 'foryou' THEN 'Foryou'
          WHEN LOWER(screen_name_evar_text) LIKE 'multimedia:videos%' THEN 'Media(Video)'
          WHEN LOWER(screen_name_evar_text) LIKE 'multimedia:podcast%' THEN 'Media(Podcast)'
          WHEN LOWER(screen_name_evar_text) LIKE 'category%' THEN 'Section Feed'
          WHEN (
            NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog author%' AND
            NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog date%'
          ) OR LOWER(TRIM(screen_name_evar_text)) LIKE 'global theme%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'collection%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'practice our insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - practices capabilities%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'mgi page%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'mq page%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book - featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - practices industries%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'report%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'practice insights topic%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'article - about us%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book - practices capabilities%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'issue%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - practices capabilities%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'podcast%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - practices industries%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'office our insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book - practices industries%'
          THEN 'Insights'
          ELSE 'Others'
        END AS Screen_type
      FROM app_hit_data
      WHERE exclude_hit = 0
        AND SUBSTR(report_suite_time, 1, 10) >= '2024-01-01'
        AND (TO_VARCHAR(hit_source) NOT IN ('5','7','8','9') OR hit_source IS NULL)
    ) wr
      ON wl.visits = wr.visits
     AND wl.dt = wr.dt
     AND wl.visit_hit_rk = wr.visit_hit_rk - 1
    GROUP BY wl.dt, wl.visitor_id, wl.operating_system, wl.Screen_type
  ),

  /* Registered: rank by visits subset, integer arithmetic, quoted "PS_PROP_ID". */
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
        SUBSTR(report_suite_time, 1, 10) AS dt,
        visits,
        visitor_id,
        operating_system,
        CASE
          WHEN screen_name_evar_text LIKE 'home0' THEN 'Explore'
          WHEN LOWER(screen_name_evar_text) LIKE 'topics' THEN 'Topics'
          WHEN LOWER(screen_name_evar_text) LIKE 'search' OR LOWER(screen_name_evar_text) LIKE 'searchresults' THEN 'Search'
          WHEN LOWER(screen_name_evar_text) LIKE 'saved' THEN 'Saved'
          WHEN LOWER(screen_name_evar_text) LIKE 'foryou' THEN 'Foryou'
          WHEN LOWER(screen_name_evar_text) LIKE 'multimedia:videos%' THEN 'Media(Video)'
          WHEN LOWER(screen_name_evar_text) LIKE 'multimedia:podcast%' THEN 'Media(Podcast)'
          WHEN LOWER(screen_name_evar_text) LIKE 'category%' THEN 'Section Feed'
          WHEN (
            NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog author%' AND
            NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog date%'
          ) OR LOWER(TRIM(screen_name_evar_text)) LIKE 'global theme%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'collection%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'practice our insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - practices capabilities%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'mgi page%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'mq page%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book - featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - practices industries%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'report%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'practice insights topic%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'article - about us%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book - practices capabilities%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'issue%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - practices capabilities%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'podcast%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - practices industries%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'office our insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book - practices industries%'
          THEN 'Insights'
          ELSE 'Others'
        END AS Screen_type,
        ROW_NUMBER() OVER (
          PARTITION BY visits
          ORDER BY
            CAST(TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(post_customer_hit_time)), '')) AS NUMBER(38,0)) ASC NULLS LAST,
            MD5(
              COALESCE(TO_VARCHAR(visits), '') || '|' ||
              COALESCE(TO_VARCHAR(visitor_id), '') || '|' ||
              COALESCE(TO_VARCHAR(operating_system), '') || '|' ||
              COALESCE(SUBSTR(report_suite_time, 1, 10), '') || '|' ||
              COALESCE(TO_VARCHAR(screen_name_evar_text), '') || '|' ||
              COALESCE(TO_VARCHAR(post_customer_hit_time), '') || '|' ||
              COALESCE(TO_VARCHAR(hitid_high), '') || '|' ||
              COALESCE(TO_VARCHAR(hitid_low), '')
            ) ASC
        ) AS visit_hit_rk,
        CAST(TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(post_customer_hit_time)), '')) AS NUMBER(38,0)) AS post_ts
      FROM app_hit_data
      WHERE exclude_hit = 0
        AND SUBSTR(report_suite_time, 1, 10) >= '2024-01-01'
        AND (TO_VARCHAR(hit_source) NOT IN ('5','7','8','9') OR hit_source IS NULL)
        AND "PS_PROP_ID" <> 0
    ) wl
    LEFT JOIN (
      SELECT
        SUBSTR(report_suite_time, 1, 10) AS dt,
        ROW_NUMBER() OVER (
          PARTITION BY visits
          ORDER BY
            CAST(TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(post_customer_hit_time)), '')) AS NUMBER(38,0)) ASC NULLS LAST,
            MD5(
              COALESCE(TO_VARCHAR(visits), '') || '|' ||
              COALESCE(TO_VARCHAR(visitor_id), '') || '|' ||
              COALESCE(TO_VARCHAR(operating_system), '') || '|' ||
              COALESCE(SUBSTR(report_suite_time, 1, 10), '') || '|' ||
              COALESCE(TO_VARCHAR(screen_name_evar_text), '') || '|' ||
              COALESCE(TO_VARCHAR(post_customer_hit_time), '') || '|' ||
              COALESCE(TO_VARCHAR(hitid_high), '') || '|' ||
              COALESCE(TO_VARCHAR(hitid_low), '')
            ) ASC
        ) AS visit_hit_rk,
        CAST(TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(post_customer_hit_time)), '')) AS NUMBER(38,0)) AS post_ts,
        visits,
        visitor_id,
        operating_system,
        CASE
          WHEN screen_name_evar_text LIKE 'home0' THEN 'Explore'
          WHEN LOWER(screen_name_evar_text) LIKE 'topics' THEN 'Topics'
          WHEN LOWER(screen_name_evar_text) LIKE 'search' OR LOWER(screen_name_evar_text) LIKE 'searchresults' THEN 'Search'
          WHEN LOWER(screen_name_evar_text) LIKE 'saved' THEN 'Saved'
          WHEN LOWER(screen_name_evar_text) LIKE 'foryou' THEN 'Foryou'
          WHEN LOWER(screen_name_evar_text) LIKE 'multimedia:videos%' THEN 'Media(Video)'
          WHEN LOWER(screen_name_evar_text) LIKE 'multimedia:podcast%' THEN 'Media(Podcast)'
          WHEN LOWER(screen_name_evar_text) LIKE 'category%' THEN 'Section Feed'
          WHEN (
            NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog author%' AND
            NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog date%'
          ) OR LOWER(TRIM(screen_name_evar_text)) LIKE 'global theme%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'collection%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'practice our insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - practices capabilities%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'mgi page%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'mq page%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book - featured insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - practices industries%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'report%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'practice insights topic%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'article - about us%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book - practices capabilities%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'issue%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - practices capabilities%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'podcast%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - practices industries%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'office our insights%' OR
              LOWER(TRIM(screen_name_evar_text)) LIKE 'book - practices industries%'
          THEN 'Insights'
          ELSE 'Others'
        END AS Screen_type
      FROM app_hit_data
      WHERE exclude_hit = 0
        AND SUBSTR(report_suite_time, 1, 10) >= '2024-01-01'
        AND (TO_VARCHAR(hit_source) NOT IN ('5','7','8','9') OR hit_source IS NULL)
        AND "PS_PROP_ID" <> 0
    ) wr
      ON wl.visits = wr.visits
     AND wl.dt = wr.dt
     AND wl.visit_hit_rk = wr.visit_hit_rk - 1
    GROUP BY wl.dt, wl.visitor_id, wl.operating_system, wl.Screen_type
  ),

  /* Combine Total and Registered */
  app_data AS (
    SELECT
      a.dt,
      a.visitor_id,
      a.operating_system,
      a.Screen_type,
      SUM(a.Total_pageTime)      AS Total_pageTime,
      SUM(b.Registered_pageTime) AS Registered_pageTime
    FROM app_total_pagetime a
    LEFT JOIN app_registered_pagetime b
      ON a.dt = b.dt
     AND a.visitor_id = b.visitor_id
     AND a.operating_system = b.operating_system
     AND a.Screen_type = b.Screen_type
    GROUP BY a.dt, a.visitor_id, a.operating_system, a.Screen_type
  )

SELECT
  a.dt,
  a.visitor_id,
  a.Screen_type,
  b.Operating_system_name,
  SUM(a.Total_pageTime)      AS Total_pageTime,
  SUM(a.Registered_pageTime) AS Registered_pageTime
FROM app_data a
LEFT JOIN operating_system b
  ON a.operating_system = b.operating_systems_id
GROUP BY a.dt, a.visitor_id, a.Screen_type, b.Operating_system_name
ORDER BY a.dt ASC, a.visitor_id ASC, a.Screen_type ASC;