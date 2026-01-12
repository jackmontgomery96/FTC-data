{{ config(materialized='view') }}

WITH distinct_visit_sid AS (
    SELECT DISTINCT 
        visits,
        sitecore_evar_id AS sitecore_id
    FROM web_hit_data
    WHERE dt >= '2025-04-03' 
        AND dt <= '2025-04-05'
        AND exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')
        AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
            OR post_evar88 IS NULL)
),
visits_sid_count AS (
    SELECT 
        visits,
        COUNT(DISTINCT sitecore_evar_id) AS sitecore_id_count,
        COUNT(DISTINCT hit_id) AS hit_id_count
    FROM web_hit_data
    WHERE dt >= '2025-04-03' 
        AND dt <= '2025-04-05'
        AND exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')
        AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
            OR post_evar88 IS NULL)
    GROUP BY visits
),
calculate_bounce_visit AS (
    SELECT 
        APS.visit_page_num,
        APS.visits AS visit,
        sitecore_id,
        CASE WHEN APS.visits = hit_bounce.visits THEN 1 ELSE 0 END AS bounce_indicator
    FROM article_practice_summary APS
    LEFT JOIN (
        SELECT visits, hit_id_count
        FROM visits_sid_count
        WHERE hit_id_count = 1
    ) hit_bounce ON APS.visits = hit_bounce.visits
    WHERE dt >= '2025-04-03' 
        AND dt <= '2025-04-05'
        AND exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')
        AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
            OR post_evar88_ua_text IS NULL)
),
bounce_rate_calculation AS (
    SELECT 
        sitecore_id,
        bounce,
        entries,
        total_visit,
        CASE WHEN bounce = 0 OR entries = 0 THEN 0 
             ELSE ROUND((bounce * 100.0) / entries, 2) 
        END AS bounce_rate
    FROM (
        SELECT 
            sitecore_id,
            SUM(CASE WHEN bounce_indicator = 1 THEN 1 ELSE 0 END) AS bounce,
            SUM(CASE WHEN visit_page_num = 1 THEN 1 ELSE 0 END) AS entries,
            COUNT(DISTINCT visit) AS total_visit
        FROM calculate_bounce_visit
        GROUP BY sitecore_id
    )
),
pagetime_calculation AS (
    SELECT 
        sitecore_id,
        SUM(pagetime) AS time_spent
    FROM article_practice_summary
    WHERE dt >= '2025-04-03' 
        AND dt <= '2025-04-05'
        AND exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')
        AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
            OR post_evar88_ua_text IS NULL)
    GROUP BY sitecore_id
),
time_spent_per_session_calc AS (
    SELECT 
        pagetime_c.sitecore_id,
        CASE WHEN time_spent = 0 OR total_visit = 0 THEN 0 
             ELSE ROUND((time_spent::FLOAT / (total_visit - bounce))::FLOAT, 2) 
        END AS time_spent_per_session
    FROM pagetime_calculation pagetime_c
    INNER JOIN bounce_rate_calculation bounce_cal ON pagetime_c.sitecore_id = bounce_cal.sitecore_id
),
pages_per_visit_KPI AS (
    SELECT 
        sitecore_id,
        ROUND(AVG(sitecore_id_count), 2) AS pages_per_visit,
        COUNT(vsc.visits) AS number_of_sessions
    FROM visits_sid_count vsc
    INNER JOIN distinct_visit_sid dvs ON vsc.visits = dvs.visits
    GROUP BY sitecore_id
),
contact_us_click_submission_KPI AS (
    SELECT 
        sitecore_evar_id AS sitecore_id,
        (SUM(CASE WHEN TRY_CAST(navigation_and_footer_click_event_indicator AS INT) = 1 
                       AND LOWER(TRIM(link_evar_name, '"')) IN ('contact us', 'contact') 
                  THEN 1 ELSE 0 END) +
         SUM(CASE WHEN TRY_CAST(event74_event_indicator AS INT) = 1 
                       AND LOWER(TRIM(link_evar_name, '"')) IN ('contact us', 'contact') 
                  THEN 1 ELSE 0 END)) AS contact_clicks_count,
        SUM(contact_us_complete_event_indicator) AS contact_submission
    FROM web_hit_data
    WHERE dt >= '2025-04-03' 
        AND dt <= '2025-04-05'
        AND exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')
        AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
            OR post_evar88 IS NULL)
    GROUP BY sitecore_evar_id
),
article_practice_KPI AS (
    SELECT 
        sitecore_id,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view,
        SUM(CASE WHEN post_page_event = 0 AND device_type = 'Mobile Phone' THEN 1 ELSE 0 END) AS page_view_count_mobile,
        SUM(pagetime) AS sum_of_page_time
    FROM article_practice_summary
    WHERE dt >= '2025-04-03' 
        AND dt <= '2025-04-05'
        AND exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')
        AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
            OR post_evar88_ua_text IS NULL)
    GROUP BY sitecore_id
),
next_page_name_wise_count AS (
    SELECT 
        sitecore_id,
        page_name,
        DENSE_RANK() OVER (PARTITION BY sitecore_id ORDER BY page_view DESC) AS rn
    FROM (
        SELECT 
            sitecore_evar_id AS sitecore_id,
            page_evar_name AS page_name,
            SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view
        FROM web_hit_data
        WHERE dt >= '2025-04-03' 
            AND dt <= '2025-04-05'
            AND exclude_hit = 0
            AND hit_source NOT IN (5, 7, 8, 9)
            AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')
            AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
                OR post_evar88 IS NULL)
            AND page_evar_name <> ''
        GROUP BY sitecore_evar_id, page_evar_name
    )
),
next_page_calc AS (
    SELECT 
        previous_page_evar_text AS previous_page_name,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS previous_page_view
    FROM web_hit_data web
    LEFT JOIN next_page_name_wise_count next_page ON web.previous_page_evar_text = next_page.page_name
    WHERE dt >= '2025-04-03' 
        AND dt <= '2025-04-05'
        AND exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')
        AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
            OR post_evar88 IS NULL)
        AND previous_page_evar_text = next_page.page_name
        AND next_page.rn = 1
    GROUP BY previous_page_evar_text
),
sitecore_pages_unique_map AS (
    SELECT sitecore_id, page_name
    FROM next_page_name_wise_count
    WHERE rn = 1
),
next_page_sitecore_mapped AS (
    SELECT 
        sitecore_id,
        previous_page_view
    FROM next_page_calc calc
    INNER JOIN sitecore_pages_unique_map sid_map ON sid_map.page_name = calc.previous_page_name
),
click_calc AS (
    SELECT 
        sitecore_evar_id AS sitecore_id,
        (SUM(search_result_click_event_indicator) + 
         SUM(contact_us_mailto_clicks_event_indicator) + 
         SUM(trending_topics_click_event_indicator) + 
         SUM(navigation_and_footer_click_event_indicator) + 
         SUM(event74_event_indicator) + 
         SUM(homepage_tout_click_event_indicator) + 
         SUM(cross_domain_click_event_indicator) + 
         SUM(interactive_pop_out_click_event_indicator) + 
         SUM(social_media_clicks_event_indicator) + 
         SUM(latest_thinking_clicks_event_indicator) + 
         SUM(new_from_mckinsey_click_event_indicator) + 
         SUM(related_content_clicks_event_indicator) + 
         SUM(about_content_clicks_event_indicator) + 
         SUM(promo_clicks_event_indicator) + 
         SUM(tout_click_event_indicator) + 
         SUM(mobile_clicks_event_indicator) + 
         SUM(careers_exit_clicks_event_indicator) + 
         SUM(most_popular_clicks_event_indicator) + 
         SUM(office_location_clicks_event_indicator) + 
         SUM(profile_filter_clicks_event_indicator) + 
         SUM(job_search_click_event_indicator) + 
         SUM(filter_selection_clicks_event_indicator) + 
         SUM(similar_jobs_click_event_indicator) + 
         SUM(careers_module_clicks_event_indicator) + 
         SUM(featured_insights_clicks_event_indicator) + 
         SUM(sign_in_initial_click_event_indicator) + 
         SUM(profile_connection_clicks_event_indicator) + 
         SUM(download_the_app_click_event_indicator) + 
         SUM(disrupter_click_event_indicator)) AS total_clicks
    FROM web_hit_data
    WHERE dt >= '2025-04-03' 
        AND dt <= '2025-04-05'
        AND exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')
        AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
            OR post_evar88 IS NULL)
    GROUP BY sitecore_evar_id
),
scroll_30_percent AS (
    SELECT 
        sitecore_id,
        CASE WHEN LOWER(SPLIT_PART(scroll_milestone_ippv_page_scroll_dwell_rate_time, '|', 4)) = 'true' 
             THEN visitor_id 
             ELSE NULL 
        END AS scroll_30_percent_visitor_id
    FROM article_practice_summary
    WHERE dt >= '2025-04-03' 
        AND dt <= '2025-04-05'
        AND exclude_hit = 0
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')
        AND (post_evar88_ua_text NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
            OR post_evar88_ua_text IS NULL)
),
sum_scroll_indicator AS (
    SELECT 
        sitecore_id,
        COUNT(DISTINCT scroll_30_percent_visitor_id) AS unique_30_percent_visitor_count
    FROM scroll_30_percent
    GROUP BY sitecore_id
)
SELECT 
    PPV.sitecore_id,
    APS.page_view,
    NPC.previous_page_view,
    CC.total_clicks,
    APS.page_view_count_mobile AS page_view_mobile,
    ROUND(APS.sum_of_page_time, 2) AS time_on_page,
    PPV.pages_per_visit,
    ROUND((APS.page_view::FLOAT / PPV.number_of_sessions)::FLOAT, 2) AS average_page_view_per_visit,
    PPV.number_of_sessions,
    CCS.contact_clicks_count AS contact_clicks,
    CCS.contact_submission AS contact_submissions,
    BRC.bounce,
    SCROLL.unique_30_percent_visitor_count AS readers_scroll_more_30_percent,
    BRC.bounce_rate,
    TSPS.time_spent_per_session,
    ROUND((NPC.previous_page_view * 100.0) / APS.page_view, 2) AS next_page_percent,
    CASE WHEN APS.page_view = 0 OR CC.total_clicks = 0 THEN 0 
         ELSE ROUND((CC.total_clicks * 100.0) / APS.page_view, 2) 
    END AS click_percent
FROM pages_per_visit_KPI PPV
INNER JOIN contact_us_click_submission_KPI CCS ON PPV.sitecore_id = CCS.sitecore_id
INNER JOIN article_practice_KPI APS ON PPV.sitecore_id = APS.sitecore_id
INNER JOIN bounce_rate_calculation BRC ON PPV.sitecore_id = BRC.sitecore_id
INNER JOIN time_spent_per_session_calc TSPS ON PPV.sitecore_id = TSPS.sitecore_id
INNER JOIN next_page_sitecore_mapped NPC ON PPV.sitecore_id = NPC.sitecore_id
INNER JOIN click_calc CC ON PPV.sitecore_id = CC.sitecore_id
INNER JOIN sum_scroll_indicator SCROLL ON PPV.sitecore_id = SCROLL.sitecore_id;