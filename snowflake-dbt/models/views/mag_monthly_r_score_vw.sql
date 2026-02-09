{{ config(materialized='view') }}

WITH
  R_Levels_CTE AS (
   SELECT
     'R0' AS R_Level
   , 'No Executive identified' AS R_Level_Description

   UNION ALL SELECT
     'R1a'
   , 'Marketing-automation outreach'

   UNION ALL SELECT
     'R1b'
   , 'Content Sharing by Partner through Smarshare'

   UNION ALL SELECT
     'R1c'
   , 'Individual Outlook email reach'

   UNION ALL SELECT
     'R1'
   , 'Not defined'

   UNION ALL SELECT
     'R2a'
   , 'Engagement on Marketing Email content'

   UNION ALL SELECT
     'R2b'
   , 'Registered to McKinsey Event'

   UNION ALL SELECT
     'R2c'
   , 'Attended a McKinsey Event'

   UNION ALL SELECT
     'R2d'
   , 'Engagement Through Email'

   UNION ALL SELECT
     'R2'
   , 'Not defined'

   UNION ALL SELECT
     'R3a'
   , 'Active conversation over email.'

   UNION ALL SELECT
     'R3b'
   , 'Outlook calendar invite'

   UNION ALL SELECT
     'R3'
   , 'Not defined'

   UNION ALL SELECT
     'R5a'
   , 'Involved in Project'

   UNION ALL SELECT
     'R5b'
   , 'Authorizing Executive'

   UNION ALL SELECT
     'R5'
   , 'Not defined'

) 
, web_client_data AS (
   SELECT
     dt
   , REPLACE(REPLACE(sitecore_evar_id, '}', ''), '{', '') AS sitecore_id
   , psid_evar_id AS user_identifier
   FROM
     WEB_HIT_DATA
   WHERE ((((exclude_hit = 0) AND (NOT (hit_source IN (5, 7, 8, 9)))) AND (dt >= TO_VARCHAR(DATEADD(month, -12, DATE_TRUNC('month', CURRENT_DATE))))) AND (dt < TO_VARCHAR(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)))))
) 
, meta_data AS (
   SELECT DISTINCT
     sitecore_id
   , title_text
   , content_type
   , TRIM(url_text) AS url_text
   FROM
     ARTICLE_INFO
   WHERE (((title_text <> '') AND (((content_type IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')) OR (SPLIT_PART(url_text, '/', 4) IN ('featured-insights'))) OR ((SPLIT_PART(url_text, '/', 6) = 'our-insights') AND (SPLIT_PART(url_text, '/', 4) IN ('industries', 'business-functions', 'capabilities'))))) OR (url_text LIKE '%www.mckinsey.com/~/media/mckinsey/email%'))
   UNION ALL SELECT DISTINCT
     sitecore_identifier AS sitecore_id
   , blog_title_text AS title_text
   , blog_content_type AS content_type
   , blog_url_text AS url_text
   FROM
     SITECORE_BLOG_INFO
   WHERE (((blog_title_text <> '') AND (((blog_content_type IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')) OR (SPLIT_PART(blog_url_text, '/', 4) IN ('featured-insights'))) OR ((SPLIT_PART(blog_url_text, '/', 6) = 'our-insights') AND (SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'business-functions', 'capabilities'))))) OR (blog_url_text LIKE '%www.mckinsey.com/~/media/mckinsey/email%'))
   UNION ALL SELECT DISTINCT
     sitecore_id
   , title AS title_text
   , content_type_name AS content_type
   , full_page_url AS url_text
   FROM
     SITECORE_UB_INFO
   WHERE (((title <> '') AND (((content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')) OR (SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights'))) OR ((SPLIT_PART(full_page_url, '/', 6) = 'our-insights') AND (SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities'))))) OR (full_page_url LIKE '%www.mckinsey.com/~/media/mckinsey/email%'))
) 
, article_data_cl AS (
   SELECT DISTINCT
     YEAR(TO_DATE(dt)) AS year_y
   , MONTH(TO_DATE(dt)) AS month_m
   , web.sitecore_id AS sitecore_id
   , ai.title_text
   , u.email_text
   FROM
     (web_client_data web
   INNER JOIN meta_data ai ON (web.sitecore_id = ai.sitecore_id))
   INNER JOIN user_subscription u ON (web.user_identifier = u.user_identifier)
) 
SELECT DISTINCT
  year_y
, month_m
, ma.sitecore_id
, ma.title_text
, rs.highest_interaction_l6m
, rl.R_Level_Description
, COUNT(DISTINCT rs.contact_identifier) AS contacts
FROM
  (monthly_crm_level_of_interaction_r_score rs
INNER JOIN R_Levels_CTE rl ON (rs.highest_interaction_l6m = rl.R_Level))
INNER JOIN article_data_cl ma ON (ma.email_text = rs.email_address)
WHERE ((rs.job_level LIKE '%C-Suite%') AND (rs.organization_name <> 'organization unknown') AND (rs.com_tagged = 'COM Tagged'))
GROUP BY year_y, month_m, ma.sitecore_id, ma.title_text, rs.highest_interaction_l6m, rl.R_Level_Description
ORDER BY contacts DESC
