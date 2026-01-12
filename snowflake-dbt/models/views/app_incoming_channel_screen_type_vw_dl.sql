{{ config(materialized='view') }}

WITH
  operating_system AS (
   SELECT DISTINCT
     OPERATING_SYSTEMS_ID as operating_systems_id
   , (CASE WHEN ((OPERATING_SYSTEMS_NAME LIKE 'iOS%') OR (OPERATING_SYSTEMS_NAME LIKE 'iPad%') OR (LOWER(OPERATING_SYSTEMS_NAME) LIKE 'mac%')) THEN 'iOS' WHEN (OPERATING_SYSTEMS_NAME LIKE 'Android%') THEN 'Android' WHEN ((OPERATING_SYSTEMS_NAME IS NULL) OR (OPERATING_SYSTEMS_NAME = '')) THEN 'Others' ELSE 'Others' END) AS Operating_system_name
   FROM
     app_operating_systems
) 
, app_data AS (
   SELECT
     dt
   , operating_system
   , Screen_type
   , SUM((CASE WHEN (Email_post_page = 0) THEN 1 ELSE 0 END)) AS Email
   , SUM((CASE WHEN (Push_post_page = 0) THEN 1 ELSE 0 END)) AS Push_Notifications
   , SUM((CASE WHEN (Direct_post_page = 0) THEN 1 ELSE 0 END)) AS Direct
   , SUM((CASE WHEN (OS_post_page = 0) THEN 1 ELSE 0 END)) AS Organic_Social
   , SUM((CASE WHEN (Others_post_page = 0) THEN 1 ELSE 0 END)) AS Others
   , SUM((CASE WHEN ((page_views = 1) AND (Home_Page = 1)) THEN 1 ELSE 0 END)) AS Recirculation_from_Home_Page
   , SUM((CASE WHEN ((page_views = 1) AND (Foryou = 1)) THEN 1 ELSE 0 END)) AS Recirculation_from_Foryou
   , SUM((CASE WHEN ((page_views = 1) AND (searchresults = 1)) THEN 1 ELSE 0 END)) AS Recirculation_from_searchresults
   , SUM(page_views) AS page_views
   FROM
     (
      SELECT
        SUBSTR(REPORT_SUITE_TIME, 1, 10) AS dt
      , OPERATING_SYSTEM as operating_system
      , (CASE 
          WHEN (SCREEN_NAME_EVAR_TEXT LIKE 'home0') THEN 'Explore' 
          WHEN (LOWER(SCREEN_NAME_EVAR_TEXT) LIKE 'topics') THEN 'Topics' 
          WHEN ((LOWER(SCREEN_NAME_EVAR_TEXT) LIKE 'search') OR (LOWER(SCREEN_NAME_EVAR_TEXT) LIKE 'searchresults')) THEN 'Search' 
          WHEN (LOWER(SCREEN_NAME_EVAR_TEXT) LIKE 'Saved') THEN 'saved' 
          WHEN (LOWER(SCREEN_NAME_EVAR_TEXT) LIKE 'foryou') THEN 'For you' 
          WHEN (LOWER(SCREEN_NAME_EVAR_TEXT) LIKE 'multimedia:videos%') THEN 'Media (Video)' 
          WHEN (LOWER(SCREEN_NAME_EVAR_TEXT) LIKE 'multimedia:podcast%') THEN 'Media (Podcast)' 
          WHEN (LOWER(SCREEN_NAME_EVAR_TEXT) LIKE 'category%') THEN 'Section Feed' 
          WHEN (((b.SITECORE_ID IS NOT NULL) AND (ARTICLE_VIEW_EVENT_INDICATOR = 1)) OR (((LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'blog%') AND (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) NOT LIKE 'blog author%') AND (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) NOT LIKE 'blog date%')) OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'global theme%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'collection%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'practice our insights%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'featured insights%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'blog post - featured insights%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'blog post - practices capabilities%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'mgi page%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'blog page - featured insights%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'mq page%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'book - featured insights%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'blog post - practices industries%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'report%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'practice insights topic%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'article - about us%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'book - practices capabilities%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'issue%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'blog page - practices capabilities%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'podcast%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'blog page - practices industries%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'book%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'office our insights%') OR (LOWER(LTRIM(RTRIM(SCREEN_NAME_EVAR_TEXT))) LIKE 'book - practices industries%'))) THEN 'Insights' 
          ELSE 'Others' 
        END) AS Screen_type
      , (CASE WHEN (LAST_TOUCH_CHANNEL_NAME_AIRSHIP = 'Email') THEN POST_PAGE_EVENT ELSE NULL END) AS Email_post_page
      , (CASE WHEN (LAST_TOUCH_CHANNEL_NAME_AIRSHIP = 'push') THEN POST_PAGE_EVENT ELSE NULL END) AS Push_post_page
      , (CASE WHEN (LAST_TOUCH_CHANNEL_NAME_AIRSHIP = 'Direct') THEN POST_PAGE_EVENT ELSE NULL END) AS Direct_post_page
      , (CASE WHEN (LAST_TOUCH_CHANNEL_NAME_AIRSHIP = 'Organic Social') THEN POST_PAGE_EVENT ELSE NULL END) AS OS_post_page
      , (CASE WHEN (LAST_TOUCH_CHANNEL_NAME_AIRSHIP IN ('Social Networks', 'Referring Domains', 'Paid Social', 'Paid Search', 'Natural Search', 'Internal', 'Display Advertising', 'Deep Link', 'ClientLink SmartShare', 'ClientLink for Cells')) THEN POST_PAGE_EVENT ELSE NULL END) AS Others_post_page
      , (CASE WHEN (POST_EVAR40 = 'home0') THEN 1 ELSE 0 END) AS Home_Page
      , (CASE WHEN (POST_EVAR40 = 'Foryou') THEN 1 ELSE 0 END) AS Foryou
      , (CASE WHEN (POST_EVAR40 = 'search') THEN 1 ELSE 0 END) AS searchresults
      , (CASE WHEN (POST_PAGE_EVENT = 0) THEN 1 ELSE 0 END) AS page_views
      FROM
        (app_hit_data_parquet_airship_vw a
      LEFT JOIN article_info b ON (REPLACE(REPLACE(a.SITECORE_PROP_ID, '{'), '}') = b.SITECORE_ID))
      WHERE ((EXCLUDE_HIT = 0) AND (NOT (HIT_SOURCE IN (5, 7, 8, 9))) AND (SUBSTR(REPORT_SUITE_TIME, 1, 10) >= '2020-01-01'))
   )  a
   GROUP BY dt, operating_system, Screen_type
) 
SELECT
  a.dt
, a.Screen_type
, b.Operating_system_name
, SUM(a.Email) AS "Email"
, SUM(a.Push_Notifications) AS "Push Notifications"
, SUM(a.Direct) AS "Direct"
, SUM(a.Organic_Social) AS "Organic Social"
, SUM(a.Others) AS "Others"
, SUM(a.Recirculation_from_Home_Page) AS "Recirculation from Home Page"
, SUM(a.Recirculation_from_Foryou) AS "Recirculation from Foryou"
, SUM(a.Recirculation_from_searchresults) AS "Recirculation from searchresults"
, SUM(a.page_views) AS "page_views"
FROM
  (app_data a
LEFT JOIN operating_system b ON (a.operating_system = b.operating_systems_id))
GROUP BY a.dt, a.Screen_type, b.Operating_system_name;