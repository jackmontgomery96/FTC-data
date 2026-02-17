{{ config(materialized='view') }}

WITH web_data AS (
   SELECT
     sitecore_evar_id,
     visitor_id,
     marketing_alias_name,
     CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS page_view,
     dt
   FROM {{ ref('web_hit_data') }}
   WHERE
     exclude_hit = 0
     AND NOT (hit_source IN (5, 7, 8, 9))
     AND CAST(dt AS DATE) >= DATEADD(month, -12, current_date)
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND marketing_alias_name IS NOT NULL
     AND NOT (marketing_alias_name IN (' ', '', '" "'))
     AND NOT (post_evar88 IN (
        'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 
        'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
        'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
        'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
     ))
     AND exclude_hit = 0
     AND (LOWER(site_section_2_evar_name) <> 'alumni' OR LOWER(site_section_2_evar_name) <> '')
     AND NOT (browser_id IN (4013648986, 4201132029, 1132913199, 1810262866))
),
psid_data AS (
   SELECT DISTINCT
     visitor_id,
     user_identifier AS indentified_psid
   FROM transit_adobe_web_visitor_psid_360
)
,
user_subscriptions AS (
   SELECT DISTINCT
     user_identifier,
     email_text
   FROM user_subscription
),
client_link AS (
   SELECT
     distinct
     organization_identifier AS cl_organization_identifier,
     TRANSFORM_ORGANIZATION_NAME as organization_name,
     email_address_text AS cl_email_address_text,
     client_opportunity_map_indicator,
     coalesce(domain_name,'') as domain_name
   FROM {{ ref('clientlink_data_360_vw') }}
   where email_address_text !=''
),
joining_data_cte AS (
   SELECT
     web_data.sitecore_evar_id,
     web_data.visitor_id,
     web_data.dt,
     psid_data.indentified_psid,
     user_subscriptions.user_identifier,
     user_subscriptions.email_text,
     client_link.organization_name,
     client_link.cl_email_address_text,
     client_link.domain_name,
     client_opportunity_map_indicator,
     CASE WHEN client_opportunity_map_indicator = 1
           AND NOT (LOWER(client_link.domain_name) LIKE '%accenture%')
           AND NOT (LOWER(marketing_alias_name) LIKE '%accenture%')
           AND NOT (LOWER(client_link.domain_name) LIKE '%mckinsey%')
         THEN 'COM'
        END AS BusinessGroup,
     web_data.page_view
   FROM web_data
   LEFT JOIN psid_data ON web_data.visitor_id = psid_data.visitor_id
   INNER JOIN user_subscriptions ON psid_data.indentified_psid = CAST(user_subscriptions.user_identifier AS VARCHAR)
   INNER JOIN client_link ON user_subscriptions.email_text = client_link.cl_email_address_text
   WHERE psid_data.indentified_psid IS NOT NULL 
     AND NOT (psid_data.indentified_psid IN ('0'))
),
final_data_cte AS (
   SELECT DISTINCT
     visitor_id,
     organization_name,
     BusinessGroup,
     CASE WHEN BusinessGroup = 'COM' THEN 1 ELSE 0 END AS CL_identifier,
     ROW_NUMBER() OVER (
        PARTITION BY visitor_id 
        ORDER BY dt DESC, 
                 CASE WHEN BusinessGroup = 'COM' THEN 1 ELSE 0 END DESC,
                 organization_name ASC
    ) AS rn
   FROM joining_data_cte
)
SELECT 
DISTINCT
  visitor_id,
  organization_name,
  BusinessGroup,
  CL_identifier
FROM final_data_cte
WHERE rn = 1
