{{ config(materialized='view', enabled=false) }}

WITH visitor_base AS (
   SELECT DISTINCT visitor_id
   FROM web_hit_data a
   WHERE (
     a.exclude_hit = 0
     AND NOT (a.hit_source IN (5, 7, 8, 9))
     AND lower(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND (
       NOT (post_evar88 IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'))
       OR post_evar88 IS NULL
     )
     AND (
       LOWER(TRIM(a.campaign_id_evar_text)) <> 'app'
       OR LOWER(TRIM(a.campaign_id_evar_text)) IS NULL
     )
   )
  ),
  psid_evar_id AS (
   SELECT DISTINCT
     a.visitor_id,
     CAST(a.psid_evar_id AS VARCHAR) AS user_identifier
   FROM web_hit_data a
   WHERE (
     a.psid_evar_id IS NOT NULL
     AND a.exclude_hit = 0
     AND NOT (a.hit_source IN (5, 7, 8, 9))
     AND LOWER(a.site_section_2_evar_name) <> 'alumni'
     AND lower(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND (
       NOT (post_evar88 IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'))
       OR post_evar88 IS NULL
     )
     AND (
       LOWER(TRIM(a.campaign_id_evar_text)) <> 'app'
       OR LOWER(TRIM(a.campaign_id_evar_text)) IS NULL
     )
   )
  ),
  hctky AS (
   SELECT DISTINCT
     a.visitor_id,
     CASE WHEN (psid_evar_id IS NULL)
               AND (LENGTH(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1)) <= 8)
          THEN CAST(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1) AS VARCHAR)
          ELSE ''
     END AS user_identifier_hctky
   FROM web_hit_data a
   WHERE (
     a.psid_evar_id IS NULL
     AND CAST(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1) AS VARCHAR) <> ''
     AND NOT (a.hit_source IN (5, 7, 8, 9))
     AND LOWER(a.site_section_2_evar_name) <> 'alumni'
     AND lower(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND (
       NOT (post_evar88 IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'))
       OR post_evar88 IS NULL
     )
     AND (
       LOWER(TRIM(a.campaign_id_evar_text)) <> 'app'
       OR LOWER(TRIM(a.campaign_id_evar_text)) IS NULL
     )
   )
  ),
  alumni AS (
   SELECT DISTINCT
     w.visitor_id,
     c.primary_email,
     c.fmno
   FROM web_hit_data w
   INNER JOIN ALUMNI_CENTER3_10037_UAT_DB.ALUMNI_DB.USER_CL_MV_AC3 c ON CAST(w.evar41 AS VARCHAR) = CAST(c.fmno AS VARCHAR)
   WHERE (
     w.evar41 IS NOT NULL
     AND w.evar41 <> ''
     AND w.exclude_hit = 0
     AND NOT (w.hit_source IN (5, 7, 8, 9))
     AND lower(w.user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND (
       NOT (w.post_evar88 IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'))
       OR w.post_evar88 IS NULL
     )
   )
  ),
  cl4p_cl4c AS (
   SELECT DISTINCT
     w.visitor_id,
     w.post_evar86
   FROM web_hit_data w
   INNER JOIN organization_contact c ON w.post_evar86 = c.contact_identifier
   INNER JOIN organization_account a ON c.organization_identifier = a.organization_identifier
   WHERE (
     w.post_evar86 IS NOT NULL
     AND w.post_evar86 <> ''
     AND NOT (a.organization_identifier IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0'))
     AND c.contact_record_type_name = 'Public Contact'
     AND c.delete_indicator_text = 'false'
     AND a.delete_indicator_text = false
     AND NOT (LOWER(c.email_address_text) LIKE '%mckinsey.com%')
     AND (
       CAST(c.email_address_text AS VARCHAR) IS NOT NULL
       OR CAST(c.email_address_text AS VARCHAR) <> ''
       OR CAST(c.email_address_text AS VARCHAR) <> ''
     )
     AND w.exclude_hit = 0
     AND NOT (w.hit_source IN (5, 7, 8, 9))
     AND lower(w.site_section_2_evar_name) <> 'alumni'
     AND lower(w.user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND (
       NOT (w.post_evar88 IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'))
       OR w.post_evar88 IS NULL
     )
   )
  ),
  final_output_2 AS (
   SELECT
     all_vis.visitor_id,
     c1.user_identifier,
     c2.user_identifier_hctky,
     c3.fmno,
     c4.post_evar86 AS cl4p_cl4c,
     COALESCE(
       NULLIF(TRIM(post_evar86), ''),
       NULLIF(TRIM(CAST(fmno AS VARCHAR)), ''),
       NULLIF(TRIM(user_identifier), ''),
       NULLIF(TRIM(user_identifier_hctky), '')
     ) AS final_identifier,
     CASE
       WHEN post_evar86 IS NOT NULL AND TRIM(post_evar86) <> '' THEN 'cl4p_cl4c'
       WHEN fmno IS NOT NULL AND TRIM(CAST(fmno AS VARCHAR)) <> '' THEN 'fmno'
       WHEN user_identifier IS NOT NULL AND TRIM(user_identifier) <> '' THEN 'user_identifier'
       WHEN user_identifier_hctky IS NOT NULL AND TRIM(user_identifier_hctky) <> '' THEN 'user_identifier_hctky'
       ELSE ''
     END AS identifier_source
   FROM all_distinct_visitor_id all_vis
   LEFT JOIN psid_evar_id c1 ON all_vis.visitor_id = c1.visitor_id
   LEFT JOIN hctky c2 ON all_vis.visitor_id = c2.visitor_id
   LEFT JOIN alumni c3 ON all_vis.visitor_id = c3.visitor_id
   LEFT JOIN cl4p_cl4c c4 ON all_vis.visitor_id = c4.visitor_id
  ),
  consider_max2_finalidenitifier AS (
   SELECT DISTINCT
     visitor_id,
     COUNT(DISTINCT final_identifier) AS num_final_ids
   FROM final_output_2
   WHERE (
     (user_identifier IS NOT NULL AND user_identifier <> '')
     OR (user_identifier_hctky IS NOT NULL AND user_identifier_hctky <> '')
     OR (CAST(fmno AS VARCHAR) <> '')
     OR (cl4p_cl4c IS NOT NULL AND cl4p_cl4c <> '')
   )
   GROUP BY visitor_id
   HAVING (COUNT(DISTINCT final_identifier) <= 2 AND COUNT(DISTINCT final_identifier) > 0)
  )
SELECT DISTINCT
  fid.visitor_id,
  f2.final_identifier,
  f2.identifier_source
FROM consider_max2_finalidenitifier fid
INNER JOIN final_output_2 f2 ON f2.visitor_id = fid.visitor_id
