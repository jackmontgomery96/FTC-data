{{ config(materialized='view') }}

WITH
  web_hit_data_filtered AS (
   SELECT
     report_suite_time,
     url_parameters_evar_text,
     sitecore_evar_id
   FROM web_hit_data
   WHERE dt >= '2024-04-01' 
     AND exclude_hit = 0 
     AND NOT (hit_source IN (5, 7, 8, 9)) 
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
     AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp') OR post_evar88 IS NULL)
) 
, url_params AS (
   SELECT
     apsp.sitecore_evar_id AS sitecore_id,
     apsp.campaign_id_evar_text,
     apsp.report_suite_time,
     whd.url_parameters_evar_text,
     SPLIT(
       CASE WHEN whd.url_parameters_evar_text LIKE '%cid=%' 
            THEN REGEXP_SUBSTR(whd.url_parameters_evar_text, 'cid=([^&]+)', 1, 1, 'e', 1) 
            ELSE apsp.campaign_id_evar_text 
       END, 
       '-'
     ) AS cid_parts
   FROM article_practice_summary apsp
   LEFT JOIN web_hit_data_filtered whd ON apsp.sitecore_evar_id = whd.sitecore_evar_id 
                                       AND apsp.report_suite_time = whd.report_suite_time
   WHERE apsp.exclude_hit = 0 
     AND NOT (apsp.hit_source IN (5, 7, 8, 9)) 
     AND LOWER(apsp.user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') 
     AND (apsp.post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp') OR apsp.post_evar88_ua_text IS NULL) 
     AND apsp.dt >= '2024-04-01'
) 
, filtered_params AS (
   SELECT *
   FROM url_params
   WHERE ARRAY_SIZE(cid_parts) >= 4 
     AND cid_parts[3] = 'mbm'
) 
, cid_parts_extracted AS (
   SELECT
     sitecore_id,
     cid_parts,
     campaign_id_evar_text,
     report_suite_time,
     IFF(ARRAY_SIZE(cid_parts) >= 1, cid_parts[0], NULL) AS campaign_code,
     IFF(ARRAY_SIZE(cid_parts) >= 2, cid_parts[1], NULL) AS channel_code,
     IFF(ARRAY_SIZE(cid_parts) >= 3, cid_parts[2], NULL) AS sub_channel_code,
     IFF(ARRAY_SIZE(cid_parts) >= 4, cid_parts[3], NULL) AS sender_code,
     IFF(ARRAY_SIZE(cid_parts) >= 5, cid_parts[4], NULL) AS creative_code,
     CASE WHEN cid_parts[0] = 'Other' AND ARRAY_SIZE(cid_parts) >= 6 
          THEN SUBSTRING(cid_parts[5], 1, 3) 
          ELSE cid_parts[0] 
     END AS theme_code,
     IFF(ARRAY_SIZE(cid_parts) >= 7, cid_parts[6], NULL) AS geography_powerhouse_code,
     IFF(ARRAY_SIZE(cid_parts) >= 8, cid_parts[7], NULL) AS audience_code,
     IFF(ARRAY_SIZE(cid_parts) >= 9, cid_parts[8], NULL) AS sub_sender_code
   FROM filtered_params
) 
, cid_mapping_filtered AS (
   SELECT
     param_name,
     cid_code,
     cid_name
   FROM cid_code_name_maping_table
) 
, cid_mapped AS (
   SELECT
     cpe.*,
     COALESCE(MAX(CASE WHEN cm.param_name = 'Campaign' AND cm.cid_code = cpe.campaign_code THEN cm.cid_name END), cpe.campaign_code) AS campaign_description,
     COALESCE(MAX(CASE WHEN cm.param_name = 'Channel' AND cm.cid_code = cpe.channel_code THEN cm.cid_name END), cpe.channel_code) AS channel,
     COALESCE(MAX(CASE WHEN cm.param_name = 'Subchannel' AND cm.cid_code = cpe.sub_channel_code THEN cm.cid_name END), cpe.sub_channel_code) AS sub_channel,
     COALESCE(MAX(CASE WHEN cm.param_name = 'Sender' AND cm.cid_code = cpe.sender_code THEN cm.cid_name END), cpe.sender_code) AS sender,
     COALESCE(MAX(CASE WHEN cm.param_name = 'Creative' AND cm.cid_code = cpe.creative_code THEN cm.cid_name END), cpe.creative_code) AS creative,
     COALESCE(MAX(CASE WHEN cm.param_name = 'Outreach' AND cm.cid_code = cpe.geography_powerhouse_code THEN cm.cid_name END), cpe.geography_powerhouse_code) AS geography,
     COALESCE(MAX(CASE WHEN cm.param_name = 'Audience' AND cm.cid_code = cpe.audience_code THEN cm.cid_name END), cpe.audience_code) AS audience,
     COALESCE(MAX(CASE WHEN cm.param_name = 'Subsender' AND cm.cid_code = cpe.sub_sender_code THEN cm.cid_name END), cpe.sub_sender_code) AS sub_sender
   FROM cid_parts_extracted cpe
   LEFT JOIN cid_mapping_filtered cm ON (
     (cm.param_name = 'Campaign' AND cm.cid_code = cpe.campaign_code) OR
     (cm.param_name = 'Channel' AND cm.cid_code = cpe.channel_code) OR
     (cm.param_name = 'Subchannel' AND cm.cid_code = cpe.sub_channel_code) OR
     (cm.param_name = 'Sender' AND cm.cid_code = cpe.sender_code) OR
     (cm.param_name = 'Creative' AND cm.cid_code = cpe.creative_code) OR
     (cm.param_name = 'Outreach' AND cm.cid_code = cpe.geography_powerhouse_code) OR
     (cm.param_name = 'Audience' AND cm.cid_code = cpe.audience_code) OR
     (cm.param_name = 'Subsender' AND cm.cid_code = cpe.sub_sender_code)
   )
   GROUP BY cpe.sitecore_id, cpe.campaign_id_evar_text, cpe.report_suite_time, cpe.cid_parts, cpe.campaign_code, cpe.channel_code, cpe.sub_channel_code, cpe.sender_code, cpe.creative_code, cpe.theme_code, cpe.geography_powerhouse_code, cpe.audience_code, cpe.sub_sender_code
) 
SELECT
  cm.sitecore_id,
  cm.campaign_id_evar_text,
  whd.url_parameters_evar_text,
  cm.cid_parts,
  cm.campaign_description,
  cm.channel,
  cm.sub_channel,
  cm.sender,
  cm.creative,
  cm.geography,
  cm.audience,
  cm.theme_code,
  cm.sub_sender,
  cm.report_suite_time AS cm_report_suite_time,
  whd.report_suite_time AS whd_report_suite_time
FROM cid_mapped cm
LEFT JOIN web_hit_data_filtered whd ON cm.sitecore_id = whd.sitecore_evar_id 
                                    AND cm.report_suite_time = whd.report_suite_time
