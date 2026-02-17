{{ config(materialized='view') }}

SELECT
        dt as report_date,
        visitor_id,
        CASE 
            WHEN psid_evar_id IS NULL THEN 
                CASE 
                    WHEN LENGTH(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1)) <= 8 
                    THEN CAST(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1) AS VARCHAR) 
                    ELSE '' 
                END
            ELSE CAST(psid_evar_id AS VARCHAR) 
        END AS unified_id,
        REPLACE(REPLACE(sitecore_evar_id, '}', ''), '{', '') AS sitecore_id,
        last_touch_marketing_channel_name AS last_touch_channel,
        page_title_evar_name AS page_title_evar,
        page_title_text AS page_title,
        post_evar139 AS persistence_cid,
        visits,
        CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS page_view,
        video_start_event_indicator,
        video_25percent_event_indicator,
        video_50percent_event_indicator,
        video_75percent_event_indicator,
        video_complete_event_indicator,
        url,
        url_parameters_evar_text,
        url_non_parameters_evar_text,
        -- Clicks
        event49_event_indicator,
        event74_event_indicator,
        navigation_and_footer_click_event_indicator,
        interactive_action_event_indicator,
        social_media_clicks_event_indicator,
        --Scroll
       (CASE WHEN ((LOWER(SPLIT_PART(scroll_milestone_ippv_page_scrolled_dwell_rate_evar_time, '|', 4)) = 'true') AND (SPLIT_PART(scroll_milestone_ippv_page_scrolled_dwell_rate_evar_time, '|', 1) = '50')) THEN 1 ELSE 0 END) scroll_50_percent_visitor_id_count
    FROM AUDIENCE_INSIGHTS_13867_UAT_DB.AIA_DATALAKE.WEB_HIT_DATA
    WHERE exclude_hit = 0
      AND dt >= '2025-12-01' AND CAST(dt AS date) < DATEADD('day', -2, current_date)
      AND hit_source NOT IN (5, 7, 8, 9)
      AND LOWER(site_section_2_evar_name) = 'careers'
      AND LOWER(user_server) IN (
          'www.mckinsey.com', 
          'www.mckinsey.com.br', 
          'www.mckinsey.de', 
          'covid-tracker.mckinsey.com', 
          'www.mckinsey.org'
      )
      AND (
          post_evar88 NOT IN (
              'iPhone MckinseyInsightsApp', 
              'Android Mobile MckinseyInsightsApp', 
              'iPad MckinseyInsightsApp', 
              'MckinseyInsightsApp', 
              'Android MckinseyInsightsApp', 
              'amazon-kendra', 
              'amazon-QBusiness', 
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 
              'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 
              'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 
              'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 
              'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +)', 
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 
              'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +)'
          ) 
          OR post_evar88 IS NULL
      )
