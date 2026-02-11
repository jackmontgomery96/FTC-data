{{ config(materialized='view') }}

WITH operating_system AS (
    SELECT DISTINCT
      operating_systems_id,
      CASE
        WHEN operating_systems_name LIKE 'iOS%' OR operating_systems_name LIKE 'iPad%' OR LOWER(operating_systems_name) LIKE 'mac%' THEN 'iOS'
        WHEN operating_systems_name LIKE 'Android%' THEN 'Android'
        WHEN operating_systems_name IS NULL OR operating_systems_name = '' THEN 'Others'
        ELSE 'Others'
      END AS Operating_system_name
    FROM app_operating_systems
  ),
  app_data AS (
    SELECT
      dt,
      country_name,
      operating_system,
      SUM(app_read_count) AS Insights_reads
    FROM (
      SELECT
        LEFT(report_suite_time, 10) AS dt,
        LOWER(TRIM(c.country_name)) AS country_name,
        operating_system,
        CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END AS app_read_count
      FROM app_hit_data a
      INNER JOIN article_info b ON REPLACE(REPLACE(a.sitecore_prop_id, '{', ''), '}') = b.sitecore_id
      LEFT JOIN web_geo_country c ON TRIM(LOWER(a.geo_country_code)) = TRIM(LOWER(c.geo_country_code))
      WHERE a.exclude_hit = 0
        AND a.hit_source NOT IN (5, 7, 8, 9)
        AND LEFT(report_suite_time, 10) >= '2020-01-01'
      UNION ALL
      SELECT
        LEFT(report_suite_time, 10) AS dt,
        LOWER(TRIM(c.country_name)) AS country_name,
        operating_system,
        CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS app_read_count
      FROM app_hit_data a
      LEFT JOIN web_geo_country c ON TRIM(LOWER(a.geo_country_code)) = TRIM(LOWER(c.geo_country_code))
      WHERE a.exclude_hit = 0
        AND a.hit_source NOT IN (5, 7, 8, 9)
        AND LEFT(report_suite_time, 10) >= '2020-01-01'
        AND (
          (LOWER(TRIM(screen_name_evar_text)) LIKE 'blog%' AND NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog author%' AND NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog date%')
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'global theme%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'collection%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'practice our insights%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'featured insights%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - featured insights%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - practices capabilities%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'mgi page%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - featured insights%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'mq page%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'book - featured insights%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - practices industries%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'report%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'practice insights topic%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'article - about us%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'book - practices capabilities%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'issue%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - practices capabilities%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'podcast%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - practices industries%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'book%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'office our insights%'
          OR LOWER(TRIM(screen_name_evar_text)) LIKE 'book - practices industries%'
        )
    ) a
    GROUP BY dt, country_name, operating_system
  )
SELECT
  a.dt,
  a.country_name,
  b.Operating_system_name,
  SUM(a.Insights_reads) AS Insights_reads
FROM app_data a
LEFT JOIN operating_system b ON a.operating_system = b.operating_systems_id
GROUP BY a.dt, a.country_name, b.Operating_system_name
