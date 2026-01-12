{{ config(materialized='view') }}

WITH
  operating_system AS (
    SELECT DISTINCT
      operating_systems_id,
      CASE
        WHEN (LOWER(operating_systems_name) LIKE 'ios%' OR LOWER(operating_systems_name) LIKE 'ipad%' OR LOWER(operating_systems_name) LIKE 'mac%') THEN 'iOS'
        WHEN (LOWER(operating_systems_name) LIKE 'android%') THEN 'Android'
        WHEN (operating_systems_name IS NULL OR TRIM(operating_systems_name) = '') THEN 'Others'
        ELSE 'Others'
      END AS operating_system_name
    FROM app_operating_systems
  ),

  base_all AS (
    SELECT
      SUBSTR(report_suite_time, 1, 10) AS dt,
      visits,
      visitor_id,
      operating_system,
      CASE
        WHEN (screen_name_evar_text LIKE 'home0') THEN 'Explore'
        WHEN (LOWER(screen_name_evar_text) LIKE 'topics') THEN 'Topics'
        WHEN (LOWER(screen_name_evar_text) LIKE 'search' OR LOWER(screen_name_evar_text) LIKE 'searchresults') THEN 'Search'
        WHEN (LOWER(screen_name_evar_text) LIKE 'saved') THEN 'Saved'
        WHEN (LOWER(screen_name_evar_text) LIKE 'foryou') THEN 'For You'
        WHEN (LOWER(screen_name_evar_text) LIKE 'multimedia:videos%') THEN 'Media (Video)'
        WHEN (LOWER(screen_name_evar_text) LIKE 'multimedia:podcast%') THEN 'Media (Podcast)'
        WHEN (LOWER(screen_name_evar_text) LIKE 'category%') THEN 'Section Feed'
        WHEN (
          (NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog author%') AND
          (NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog date%')
        ) OR
          LOWER(TRIM(screen_name_evar_text)) LIKE 'global theme%' OR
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
      post_customer_hit_time,

      /* Safe numeric conversions: NULL for empty/non-numeric */
      TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(post_customer_hit_time)), '')) AS ts_num,
      TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(hitid_high)), ''))           AS hitid_high_num,
      TRY_TO_NUMBER(NULLIF(TRIM(TO_VARCHAR(hitid_low)),  ''))           AS hitid_low_num,

      ps_prop_id,
      exclude_hit,
      hit_source
    FROM app_hit_data
    WHERE exclude_hit = 0
      AND (TO_VARCHAR(hit_source) NOT IN ('5','7','8','9') OR hit_source IS NULL)
      AND SUBSTR(report_suite_time, 1, 10) >= '2024-01-01'
  ),

  app_total_pagetime AS (
    SELECT
      wl.dt,
      wl.visitor_id,
      wl.operating_system,
      wl.Screen_type,
      SUM(
        CASE
          WHEN wr.ts_num IS NULL OR wl.ts_num IS NULL THEN 0
          WHEN wr.ts_num >= wl.ts_num THEN wr.ts_num - wl.ts_num
          ELSE 0
        END
      ) AS total_page_time
    FROM (
      SELECT
        *,
        ROW_NUMBER() OVER (
          PARTITION BY visits, visitor_id, operating_system, dt, Screen_type
          ORDER BY
            ts_num ASC NULLS LAST,
            COALESCE(hitid_high_num, 0) ASC,
            COALESCE(hitid_low_num,  0) ASC
            /* If needed, add final tie-breaker:
               , MD5(CONCAT_WS('|', TO_VARCHAR(visits), TO_VARCHAR(visitor_id), TO_VARCHAR(operating_system), dt, Screen_type, COALESCE(TO_VARCHAR(post_customer_hit_time), '')))
            */
        ) AS visit_hit_rk
      FROM base_all
    ) wl
    LEFT JOIN (
      SELECT
        *,
        ROW_NUMBER() OVER (
          PARTITION BY visits, visitor_id, operating_system, dt, Screen_type
          ORDER BY
            ts_num ASC NULLS LAST,
            COALESCE(hitid_high_num, 0) ASC,
            COALESCE(hitid_low_num,  0) ASC
        ) AS visit_hit_rk
      FROM base_all
    ) wr
      ON wl.dt = wr.dt
     AND wl.visit_hit_rk = wr.visit_hit_rk - 1
     AND wl.Screen_type = wr.Screen_type
     AND wl.operating_system = wr.operating_system
     AND wl.visitor_id = wr.visitor_id
     AND wl.visits = wr.visits
    GROUP BY wl.dt, wl.visitor_id, wl.operating_system, wl.Screen_type
  ),

  app_registered_pagetime AS (
    SELECT DISTINCT
      wl.dt,
      wl.visitor_id,
      wl.operating_system,
      wl.Screen_type,
      SUM(
        CASE
          WHEN wr.ts_num IS NULL OR wl.ts_num IS NULL THEN 0
          WHEN wr.ts_num >= wl.ts_num THEN wr.ts_num - wl.ts_num
          ELSE 0
        END
      ) AS registered_page_time
    FROM (
      SELECT
        *,
        ROW_NUMBER() OVER (
          PARTITION BY visits, visitor_id, operating_system, dt, Screen_type
          ORDER BY
            ts_num ASC NULLS LAST,
            COALESCE(hitid_high_num, 0) ASC,
            COALESCE(hitid_low_num,  0) ASC
        ) AS visit_hit_rk
      FROM base_all
      WHERE ps_prop_id <> 0
      /* If ps_prop_id is quoted or case-sensitive in Snowflake, replace with the exact identifier, e.g., "PS_PROP_ID" <> 0 */
    ) wl
    LEFT JOIN (
      SELECT
        *,
        ROW_NUMBER() OVER (
          PARTITION BY visits, visitor_id, operating_system, dt, Screen_type
          ORDER BY
            ts_num ASC NULLS LAST,
            COALESCE(hitid_high_num, 0) ASC,
            COALESCE(hitid_low_num,  0) ASC
        ) AS visit_hit_rk
      FROM base_all
      WHERE ps_prop_id <> 0
      /* Replace with exact identifier if needed */
    ) wr
      ON wl.dt = wr.dt
     AND wl.visit_hit_rk = wr.visit_hit_rk - 1
     AND wl.Screen_type = wr.Screen_type
     AND wl.operating_system = wr.operating_system
     AND wl.visitor_id = wr.visitor_id
     AND wl.visits = wr.visits
    GROUP BY wl.dt, wl.visitor_id, wl.operating_system, wl.Screen_type
  ),

  app_guest_pagetime AS (
    SELECT DISTINCT
      wl.dt,
      wl.visitor_id,
      wl.operating_system,
      wl.Screen_type,
      SUM(
        CASE
          WHEN wr.ts_num IS NULL OR wl.ts_num IS NULL THEN 0
          WHEN wr.ts_num >= wl.ts_num THEN wr.ts_num - wl.ts_num
          ELSE 0
        END
      ) AS guest_page_time
    FROM (
      SELECT
        *,
        ROW_NUMBER() OVER (
          PARTITION BY visits, visitor_id, operating_system, dt, Screen_type
          ORDER BY
            ts_num ASC NULLS LAST,
            COALESCE(hitid_high_num, 0) ASC,
            COALESCE(hitid_low_num,  0) ASC
        ) AS visit_hit_rk
      FROM base_all
      WHERE ps_prop_id = 0
      /* If ps_prop_id is quoted/case-sensitive, replace accordingly, e.g., "PS_PROP_ID" = 0 */
    ) wl
    LEFT JOIN (
      SELECT
        *,
        ROW_NUMBER() OVER (
          PARTITION BY visits, visitor_id, operating_system, dt, Screen_type
          ORDER BY
            ts_num ASC NULLS LAST,
            COALESCE(hitid_high_num, 0) ASC,
            COALESCE(hitid_low_num,  0) ASC
        ) AS visit_hit_rk
      FROM base_all
      WHERE ps_prop_id = 0
      /* Replace with exact identifier if needed */
    ) wr
      ON wl.dt = wr.dt
     AND wl.visit_hit_rk = wr.visit_hit_rk - 1
     AND wl.Screen_type = wr.Screen_type
     AND wl.operating_system = wr.operating_system
     AND wl.visitor_id = wr.visitor_id
     AND wl.visits = wr.visits
    GROUP BY wl.dt, wl.visitor_id, wl.operating_system, wl.Screen_type
  ),

  app_data AS (
    SELECT
      a.dt,
      a.visitor_id,
      a.operating_system,
      a.Screen_type,
      SUM(a.total_page_time)       AS Total_pageTime,
      SUM(b.registered_page_time)  AS Registered_pageTime,
      SUM(c.guest_page_time)       AS guest_page_time
    FROM app_total_pagetime a
    LEFT JOIN app_registered_pagetime b
      ON a.dt = b.dt
     AND a.visitor_id = b.visitor_id
     AND a.Screen_type = b.Screen_type
     AND a.operating_system = b.operating_system
    LEFT JOIN app_guest_pagetime c
      ON a.dt = c.dt
     AND a.visitor_id = c.visitor_id
     AND a.Screen_type = c.Screen_type
     AND a.operating_system = c.operating_system
    GROUP BY a.dt, a.visitor_id, a.operating_system, a.Screen_type
  )

SELECT
  a.dt,
  a.visitor_id,
  a.Screen_type,
  b.operating_system_name AS Operating_system_name,
  SUM(a.Total_pageTime)      AS Total_pageTime,
  SUM(a.Registered_pageTime) AS Registered_pageTime,
  SUM(a.guest_page_time)     AS Guest_pageTime
FROM app_data a
LEFT JOIN operating_system b
  ON a.operating_system = b.operating_systems_id
GROUP BY a.dt, a.visitor_id, a.Screen_type, b.operating_system_name
ORDER BY a.dt ASC, a.visitor_id ASC, a.Screen_type ASC;