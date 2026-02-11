{{ config(materialized='view') }}

WITH operating_system AS (
    SELECT DISTINCT
        operating_systems_id,
        CASE 
            WHEN operating_systems_name LIKE 'iOS%' 
                 OR operating_systems_name LIKE 'iPad%' 
                 OR LOWER(operating_systems_name) LIKE 'mac%' THEN 'iOS'
            WHEN operating_systems_name LIKE 'Android%' THEN 'Android'
            WHEN operating_systems_name IS NULL OR operating_systems_name = '' THEN 'Others'
            ELSE 'Others'
        END AS Operating_system_name
    FROM app_operating_systems
),
all_users AS (
    SELECT
        dt,
        sitecore_id,
        title,
        operating_system,
        SUM(app_read_count) AS page_views
    FROM (
        SELECT
            SUBSTR(report_suite_time, 1, 10) AS dt,
            REPLACE(REPLACE(a.sitecore_evar_id, '{', ''), '}', '') AS sitecore_id,
            article_title_name_evar_name AS title,
            operating_system,
            CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END AS app_read_count
        FROM app_hit_data a
        INNER JOIN article_info b
            ON REPLACE(REPLACE(a.sitecore_prop_id, '{', ''), '}', '') = b.sitecore_id
        WHERE exclude_hit = 0
          AND hit_source NOT IN (5,7,8,9)
          AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'

        UNION ALL

        SELECT
            SUBSTR(report_suite_time, 1, 10) AS dt,
            REPLACE(REPLACE(a.sitecore_evar_id, '{', ''), '}', '') AS sitecore_id,
            article_title_name_evar_name AS title,
            operating_system,
            CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS app_read_count
        FROM app_hit_data a
        WHERE exclude_hit = 0
          AND hit_source NOT IN (5,7,8,9)
          AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
          AND (
              (LOWER(TRIM(screen_name_evar_text)) LIKE 'blog%' 
               AND LOWER(TRIM(screen_name_evar_text)) NOT LIKE 'blog author%' 
               AND LOWER(TRIM(screen_name_evar_text)) NOT LIKE 'blog date%')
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
    ) AS c
    GROUP BY dt, sitecore_id, title, operating_system
),
registered_psid_exists AS (
    SELECT
        dt,
        sitecore_id,
        title,
        operating_system,
        SUM(app_read_count) AS registered_views
    FROM (
        SELECT
            SUBSTR(report_suite_time, 1, 10) AS dt,
            REPLACE(REPLACE(a.sitecore_evar_id, '{', ''), '}', '') AS sitecore_id,
            article_title_name_evar_name AS title,
            operating_system,
            CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END AS app_read_count
        FROM app_hit_data a
        INNER JOIN article_info b
            ON REPLACE(REPLACE(a.sitecore_prop_id, '{', ''), '}', '') = b.sitecore_id
        WHERE exclude_hit = 0
          AND hit_source NOT IN (5,7,8,9)
          AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
          AND ps_prop_id <> 0

        UNION ALL

        SELECT
            SUBSTR(report_suite_time, 1, 10) AS dt,
            REPLACE(REPLACE(a.sitecore_evar_id, '{', ''), '}', '') AS sitecore_id,
            article_title_name_evar_name AS title,
            operating_system,
            CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS app_read_count
        FROM app_hit_data a
        WHERE exclude_hit = 0
          AND hit_source NOT IN (5,7,8,9)
          AND SUBSTR(report_suite_time, 1, 10) >= '2020-01-01'
          AND ps_prop_id <> 0
          AND (
              (LOWER(TRIM(screen_name_evar_text)) LIKE 'blog%' 
               AND LOWER(TRIM(screen_name_evar_text)) NOT LIKE 'blog author%' 
               AND LOWER(TRIM(screen_name_evar_text)) NOT LIKE 'blog date%')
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
    ) AS c
    GROUP BY dt, sitecore_id, title, operating_system
),
app_data AS (
    SELECT
        a.dt,
        a.sitecore_id,
        a.title,
        a.operating_system,
        SUM(a.page_views) AS page_views,
        SUM(b.registered_views) AS registered_views
    FROM all_users a
    LEFT JOIN registered_psid_exists b
        ON a.dt = b.dt
       AND a.sitecore_id = b.sitecore_id
       AND a.operating_system = b.operating_system
    GROUP BY a.dt, a.sitecore_id, a.title, a.operating_system
)
SELECT
    a.dt,
    a.sitecore_id,
    a.title,
    b.Operating_system_name,
    SUM(a.page_views) AS page_views,
    SUM(a.registered_views) AS registered_views,
    (SUM(a.page_views) - SUM(a.registered_views)) AS Guest_views
FROM app_data a
LEFT JOIN operating_system b
    ON a.operating_system = b.operating_systems_id
GROUP BY a.dt, a.sitecore_id, a.title, b.Operating_system_name
