{{ config(materialized='view') }}

WITH web_client_data AS (
  SELECT
    REPLACE(REPLACE(sitecore_evar_id, '}', ''), '{', '') AS sitecore_id,
    psid_evar_id                                      AS user_identifier,
    SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS web_reads
  FROM {{ ref('web_hit_data') }}
  WHERE exclude_hit = 0
    AND hit_source NOT IN (5, 7, 8, 9)
  GROUP BY REPLACE(REPLACE(sitecore_evar_id, '}', ''), '{', ''), psid_evar_id
),

meta_data AS (
  SELECT DISTINCT sitecore_id, title_text
  FROM {{ ref('article_info') }}

  UNION ALL

  SELECT DISTINCT sitecore_identifier AS sitecore_id, blog_title_text AS title_text
  FROM {{ ref('sitecore_blog_info') }}

  UNION ALL

  SELECT DISTINCT sitecore_id, title AS title_text
  FROM {{ ref('sitecore_ub_info') }}
),

article_data_cl AS (
  SELECT DISTINCT
    web.sitecore_id,
    ai.title_text,
    u.email_text,
    web.web_reads
  FROM web_client_data web
  INNER JOIN meta_data ai ON web.sitecore_id = ai.sitecore_id
  INNER JOIN {{ ref('user_subscription') }} u ON web.user_identifier = u.user_identifier
)

SELECT DISTINCT
  ma.sitecore_id,
  ma.title_text AS article_title,
  rs.organization_name,
  rs.COM_INDUSTRY AS organization_industry_name,
  ma.web_reads AS page_visit_count
FROM {{ ref('crm_level_of_interaction_r_score') }} rs
INNER JOIN article_data_cl ma ON ma.email_text = rs.email_address
WHERE rs.organization_name <> 'organization unknown'
  AND rs.com_tagged = 'COM Tagged'
  AND rs.job_title <> ''
