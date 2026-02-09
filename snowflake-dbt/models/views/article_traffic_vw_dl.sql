{{ config(materialized='view') }}

SELECT
  a.dt AS traffic_date,
  a.sitecore_id AS sitecore_id,
  b.page_views AS page_view_count,
  b.hitvisits AS visit_count,
  b.hitvisitors AS visitor_count,
  b.total_time_spent AS total_time_spent_count,
  d.hitpv AS app_page_view_count,
  d.article_views_app AS app_article_page_view_count,
  d.hitvisits AS app_visit_count,
  d.hitvisitors AS app_visitor_count,
  b.engaged_visits AS engage_visit_count,
  b.natural_search_visits AS natural_search_visit_count,
  b.email_visits AS email_visit_count,
  b.direct_visits AS direct_visit_count,
  b.social_media_visits AS social_media_visit_count,
  b.scroll_milestones AS scroll_milestone_count,
  b.downloads AS download_count,
  b.prints AS print_count,
  b.fifty_percent_scrolled_hits AS "50_percent_scrolled_hit_count",
  b.most_popular_clicks AS most_popular_click_count,
  b.related_content_clicks AS related_content_click_count,
  b.disruptor_clicks AS disruptor_click_count,
  b.social_shares AS social_share_count,
  b.email_starts AS email_start_count,
  b.contact_us_starts AS contact_us_start_count,
  b.contact_us_completes AS contact_us_complete_count,
  b.social_media_channel_clicks AS social_media_channel_click_count,
  b.body_link AS body_link_count,
  b.internal_link AS internal_link_count,
  e.social_shares AS app_social_shares_count,
  e.save_article_count AS app_save_article_count
FROM (
   SELECT
     REPLACE(REPLACE(sitecore_id, '{'), '}') AS sitecore_id,
     dt
   FROM article_practice_summary
   WHERE sitecore_id <> ''
     AND LOWER(site_section_2_name) <> 'alumni'
     AND page_type_name IN ('Article', 'Article - About Us')
     AND ((dt >= '2020-06-09' AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')) OR dt < '2020-06-09')
     AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88_ua_text IS NULL)
   GROUP BY REPLACE(REPLACE(sitecore_id, '{'), '}'), dt
   
   UNION
   
   SELECT
     REPLACE(REPLACE(sitecore_prop_id, '{'), '}') AS sitecore_id,
     SUBSTR(report_suite_time, 1, 10) AS dt
   FROM app_hit_data
   WHERE sitecore_prop_id <> ''
     AND exclude_hit = 0
     AND hit_source NOT IN (5, 7, 8, 9)
     AND SUBSTR(report_suite_time, 1, 10) IN (SELECT DISTINCT date FROM web_load_control_file)
   GROUP BY REPLACE(REPLACE(sitecore_prop_id, '{'), '}'), SUBSTR(report_suite_time, 1, 10)
) a
LEFT JOIN (
   SELECT
     dt,
     REPLACE(REPLACE(sitecore_id, '{'), '}') AS sitecore_id,
     SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_views,
     COUNT(DISTINCT visits) AS hitvisits,
     COUNT(DISTINCT visitor_id) AS hitvisitors,
     SUM(pageTime) AS total_time_spent,
     SUM(download_event_indicator) AS downloads,
     SUM(print_event_indicator) AS prints,
     SUM(most_popular_clicks_event_indicator) AS most_popular_clicks,
     SUM(related_content_clicks_event_indicator) AS related_content_clicks,
     SUM(disrupter_click_event_indicator) AS disruptor_clicks,
     SUM(social_media_shares_event_indicator) AS social_shares,
     SUM(email_a_colleague_event_indicator) AS email_starts,
     SUM(contact_us_start_event_indicator) AS contact_us_starts,
     SUM(contact_us_complete_event_indicator) AS contact_us_completes,
     SUM(social_media_clicks_event_indicator) AS social_media_channel_clicks,
     SUM(scroll_milestone_event_indicator) AS scroll_milestones,
     SUM(CASE WHEN SPLIT_PART(scroll_milestone_ippv_page_scroll_dwell_rate_time, '|', 1) = '50' 
              AND SPLIT_PART(scroll_milestone_ippv_page_scroll_dwell_rate_time, '|', 4) = 'true' 
              AND scroll_milestone_event_indicator >= 1 THEN 1 ELSE 0 END) AS fifty_percent_scrolled_hits,
     COUNT(DISTINCT CASE WHEN (scroll_milestone_event_indicator >= 1 AND SPLIT_PART(scroll_milestone_ippv_page_scroll_dwell_rate_time, '|', 1) = '50' AND SPLIT_PART(scroll_milestone_ippv_page_scroll_dwell_rate_time, '|', 4) = 'true')
                           OR social_media_shares_event_indicator >= 1
                           OR print_event_indicator >= 1
                           OR download_event_indicator >= 1
                           OR most_popular_clicks_event_indicator >= 1
                           OR related_content_clicks_event_indicator >= 1
                           OR disrupter_click_event_indicator >= 1
                           OR (generic_event_event_indicator >= 1 AND event_category_name = 'body link' AND event_action_name = 'clicked')
                      THEN visits ELSE NULL END) AS engaged_visits,
     COUNT(DISTINCT CASE WHEN last_touch_marketing_channel_name = 'Natural Search' THEN visits ELSE NULL END) AS natural_search_visits,
     COUNT(DISTINCT CASE WHEN last_touch_marketing_channel_name = 'Email' THEN visits ELSE NULL END) AS email_visits,
     COUNT(DISTINCT CASE WHEN last_touch_marketing_channel_name = 'Direct' THEN visits ELSE NULL END) AS direct_visits,
     COUNT(DISTINCT CASE WHEN last_touch_marketing_channel_name IN ('Organic Social', 'Paid Social', 'Social Networks') THEN visits ELSE NULL END) AS social_media_visits,
     SUM(CASE WHEN generic_event_event_indicator >= 1 AND event_category_name = 'body link' AND event_action_name = 'clicked' THEN 1 ELSE 0 END) AS body_link,
     SUM(CASE WHEN generic_event_event_indicator >= 1 AND event_category_name = 'internal links' AND event_action_name = 'clicked' AND page_evar_name LIKE 'interactive|%' THEN 1 ELSE 0 END) AS internal_link
   FROM article_practice_summary
   WHERE sitecore_id <> ''
     AND page_type_name IN ('Article', 'Article - About Us')
     AND LOWER(site_section_2_name) <> 'alumni'
     AND ((dt >= '2020-06-09' AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')) OR dt < '2020-06-09')
     AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88_ua_text IS NULL)
   GROUP BY dt, REPLACE(REPLACE(sitecore_id, '{'), '}')
) b ON a.dt = b.dt AND a.sitecore_id = b.sitecore_id
LEFT JOIN (
   SELECT
     SUBSTR(report_suite_time, 1, 10) AS dt,
     REPLACE(REPLACE(sitecore_prop_id, '{'), '}') AS sitecore_prop_id,
     SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS hitpv,
     SUM(CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END) AS article_views_app,
     COUNT(DISTINCT visits) AS hitvisits,
     COUNT(DISTINCT visitor_id) AS hitvisitors
   FROM app_hit_data
   WHERE sitecore_prop_id <> ''
     AND exclude_hit = 0
     AND hit_source NOT IN (5, 7, 8, 9)
     AND SUBSTR(report_suite_time, 1, 10) IN (SELECT DISTINCT date FROM web_load_control_file)
   GROUP BY SUBSTR(report_suite_time, 1, 10), REPLACE(REPLACE(sitecore_prop_id, '{'), '}')
) d ON a.dt = d.dt AND a.sitecore_id = d.sitecore_prop_id
LEFT JOIN (
   SELECT
     SUBSTR(report_suite_time, 1, 10) AS dt,
     REPLACE(REPLACE(sitecore_evar_id, '{'), '}') AS sitecore_evar_id,
     SUM(share_article_event_indicator) AS social_shares,
     SUM(save_article_event_indicator) AS save_article_count
   FROM app_hit_data
   WHERE sitecore_evar_id <> ''
     AND exclude_hit = 0
     AND hit_source NOT IN (5, 7, 8, 9)
     AND SUBSTR(report_suite_time, 1, 10) IN (SELECT DISTINCT date FROM web_load_control_file)
   GROUP BY SUBSTR(report_suite_time, 1, 10), REPLACE(REPLACE(sitecore_evar_id, '{'), '}')
) e ON a.dt = e.dt AND a.sitecore_id = e.sitecore_evar_id
