{{ config(materialized='view') }}

WITH
  distinct_visit_sid AS (
   SELECT DISTINCT
     visits,
     sitecore_evar_id AS sitecore_id
   FROM web_hit_data
   WHERE dt >= '2025-03-01' 
     AND exclude_hit = 0 
     AND NOT (hit_source IN (5, 7, 8, 9)) 
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com') 
     AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp') OR post_evar88 IS NULL)
) 
, visits_sid_count AS (
   SELECT
     visits,
     COUNT(DISTINCT sitecore_evar_id) AS sitecore_id_count,
     COUNT(DISTINCT hit_id) AS hit_id_count
   FROM web_hit_data
   WHERE dt >= '2025-03-01' 
     AND exclude_hit = 0 
     AND NOT (hit_source IN (5, 7, 8, 9)) 
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com') 
     AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp') OR post_evar88 IS NULL)
   GROUP BY visits
) 
, article_practice_KPI AS (
   SELECT
     sitecore_id,
     last_touch_marketing_channel_name,
     url,
     COUNT(DISTINCT visitor_id) AS Unique_visitors,
     COUNT(DISTINCT visits) AS visits,
     dt,
     SUM(CASE WHEN (post_page_event = 0) THEN 1 ELSE 0 END) AS page_view,
     SUM(CASE WHEN (post_page_event = 0 AND device_type = 'Mobile Phone') THEN 1 ELSE 0 END) AS page_view_count_mobile,
     SUM(pagetime) AS sum_of_page_time
   FROM article_practice_summary
   WHERE dt >= '2025-03-01' 
     AND exclude_hit = 0 
     AND NOT (hit_source IN (5, 7, 8, 9)) 
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com') 
     AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp') OR post_evar88_ua_text IS NULL)
   GROUP BY sitecore_id, last_touch_marketing_channel_name, url, dt
) 
, pages_per_visit_KPI AS (
   SELECT
     sitecore_id,
     ROUND(AVG(sitecore_id_count), 2) AS pages_per_visit,
     COUNT(vsc.visits) AS number_of_sessions
   FROM visits_sid_count vsc
   INNER JOIN distinct_visit_sid dvs ON vsc.visits = dvs.visits
   GROUP BY sitecore_id
) 
, link_clicks AS (
   SELECT
     SUM(event74_event_indicator + navigation_and_footer_click_event_indicator + interactive_action_event_indicator) AS All_buttons_clicked,
     SUM(event74_event_indicator) AS Navigation_ev74,
     SUM(navigation_and_footer_click_event_indicator) AS navigation_and_footer_ev16,
     SUM(interactive_action_event_indicator) AS interactive_action_ev24,
     sitecore_id,
     visitor_id,
     link_evar_name AS link_text,
     url
   FROM article_practice_summary a
   WHERE dt >= '2025-03-01' 
     AND exclude_hit = 0 
     AND NOT (hit_source IN (5, 7, 8, 9)) 
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com') 
     AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp') OR post_evar88_ua_text IS NULL)
   GROUP BY sitecore_id, visitor_id, link_evar_name, url
) 
SELECT
  PPV.sitecore_id AS sitecore_id,
  LC.link_text,
  LC.visitor_id,
  LC.All_buttons_clicked,
  LC.Navigation_ev74,
  LC.navigation_and_footer_ev16,
  LC.interactive_action_ev24,
  LC.url
FROM pages_per_visit_KPI PPV
INNER JOIN article_practice_KPI APS ON PPV.sitecore_id = APS.sitecore_id
INNER JOIN link_clicks LC ON PPV.sitecore_id = LC.sitecore_id
