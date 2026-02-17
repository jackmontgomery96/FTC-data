{{ config(materialized='view') }}

WITH
  web_client_data AS (
   SELECT
     replace(replace(sitecore_evar_id, '}', ''), '{', '') AS sitecore_id,
     psid_evar_id AS user_identifier
   FROM {{ ref('web_hit_data') }}
   WHERE exclude_hit = 0 AND hit_source NOT IN (5, 7, 8, 9)
) 
, meta_data AS (
   SELECT DISTINCT sitecore_id, title_text
   FROM {{ ref('article_info') }}
   UNION ALL
   SELECT DISTINCT sitecore_identifier AS sitecore_id, blog_title_text AS title_text
   FROM {{ ref('sitecore_blog_info') }}
   UNION ALL
   SELECT DISTINCT sitecore_id, title AS title_text
   FROM {{ ref('sitecore_ub_info') }}
) 
, article_data_cl AS (
   SELECT DISTINCT
     web.sitecore_id AS sitecore_id,
     ai.title_text,
     u.email_text
   FROM web_client_data web
   INNER JOIN meta_data ai ON web.sitecore_id = ai.sitecore_id
   INNER JOIN user_subscription u ON web.user_identifier = u.user_identifier
) 
SELECT DISTINCT
  ma.sitecore_id,
  ma.title_text,
  CASE 
    WHEN (rs.job_title LIKE '%Chief Digital%' OR rs.job_title LIKE '%CDO%' OR lower(rs.job_title) = 'cdo') THEN 'Chief Digital Officer'
    WHEN (rs.job_title LIKE '%Chief Executive%' OR rs.job_title LIKE '%CEO%' OR lower(rs.job_title) = 'ceo') THEN 'Chief Executive Officer'
    WHEN (rs.job_title LIKE '%Chief Financial%' OR rs.job_title LIKE '%CFO%' OR lower(rs.job_title) = 'cfo') THEN 'Chief Financial Officer'
    WHEN (rs.job_title LIKE '%Chief Human Resource%' OR rs.job_title LIKE '%CHRO%' OR lower(rs.job_title) = 'chro') THEN 'Chief Human Resources Officer'
    WHEN (rs.job_title LIKE '%Chief Information%' OR rs.job_title LIKE '%CIO%' OR lower(rs.job_title) = 'cio') THEN 'Chief Information Officer'
    WHEN (rs.job_title LIKE '%Chief Marketing%' OR rs.job_title LIKE '%CMO%' OR lower(rs.job_title) = 'cmo') THEN 'Chief Marketing Officer'
    WHEN (rs.job_title LIKE '%Chief Operating%' OR rs.job_title LIKE '%COO%' OR lower(rs.job_title) = 'coo') THEN 'Chief Operating Officer'
    WHEN (rs.job_title LIKE '%Chief Technology%' OR rs.job_title LIKE '%Chief Technical%' OR rs.job_title LIKE '%CTO%' OR lower(rs.job_title) = 'cto') THEN 'Chief Technology Officer'
    ELSE 'C-Level Executives (uncategorised)'
  END AS title,
  COUNT(DISTINCT rs.contact_identifier) AS contacts
FROM {{ ref('crm_level_of_interaction_r_score') }} rs
INNER JOIN article_data_cl ma ON ma.email_text = rs.email_address
WHERE rs.job_level LIKE '%C-Suite%'
  AND rs.organization_name <> 'organization unknown'
  AND rs.com_tagged = 'COM Tagged'
  AND rs.job_title <> ''
GROUP BY ma.title_text, ma.sitecore_id, 
  CASE 
    WHEN (rs.job_title LIKE '%Chief Digital%' OR rs.job_title LIKE '%CDO%' OR lower(rs.job_title) = 'cdo') THEN 'Chief Digital Officer'
    WHEN (rs.job_title LIKE '%Chief Executive%' OR rs.job_title LIKE '%CEO%' OR lower(rs.job_title) = 'ceo') THEN 'Chief Executive Officer'
    WHEN (rs.job_title LIKE '%Chief Financial%' OR rs.job_title LIKE '%CFO%' OR lower(rs.job_title) = 'cfo') THEN 'Chief Financial Officer'
    WHEN (rs.job_title LIKE '%Chief Human Resource%' OR rs.job_title LIKE '%CHRO%' OR lower(rs.job_title) = 'chro') THEN 'Chief Human Resources Officer'
    WHEN (rs.job_title LIKE '%Chief Information%' OR rs.job_title LIKE '%CIO%' OR lower(rs.job_title) = 'cio') THEN 'Chief Information Officer'
    WHEN (rs.job_title LIKE '%Chief Marketing%' OR rs.job_title LIKE '%CMO%' OR lower(rs.job_title) = 'cmo') THEN 'Chief Marketing Officer'
    WHEN (rs.job_title LIKE '%Chief Operating%' OR rs.job_title LIKE '%COO%' OR lower(rs.job_title) = 'coo') THEN 'Chief Operating Officer'
    WHEN (rs.job_title LIKE '%Chief Technology%' OR rs.job_title LIKE '%Chief Technical%' OR rs.job_title LIKE '%CTO%' OR lower(rs.job_title) = 'cto') THEN 'Chief Technology Officer'
    ELSE 'C-Level Executives (uncategorised)'
  END
ORDER BY contacts DESC
