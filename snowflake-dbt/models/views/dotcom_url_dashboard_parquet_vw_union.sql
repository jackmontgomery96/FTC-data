{{ config(materialized='view') }}

WITH web_hit_filtered AS (
    SELECT
        dt AS traffic_date
      , sitecore_evar_id AS sitecore_id
      , page_evar_name AS page_name
      , REPLACE(url, '/business-functions/', '/capabilities/') AS url
      , visits
      , post_page_event
      , visitor_ID
      , download_event_indicator
      , event71_event_indicator
      , social_media_shares_event_indicator
      , non_social_share_event_indicator
      , scroll_milestone_event_indicator
      , generic_event_event_indicator
      , most_popular_clicks_event_indicator
      , related_content_clicks_event_indicator
      , latest_thinking_clicks_event_indicator
      , email_a_colleague_event_indicator
      , download_the_full_issue_event_indicator
    FROM web_hit_data
    WHERE (
        dt = (
            SELECT MAX(date)
            FROM web_load_control_file
        ) 
        AND LOWER(site_section_2_evar_name) <> 'alumni'
        AND sitecore_evar_id != ''
        AND (NOT (
            post_evar88 IN (
                'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp',
                'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp',
                'amazon-kendra', 'amazon-QBusiness',
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
                'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
                'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
            )
        ) OR post_evar88 is NULL)
        AND exclude_hit = 0
        AND NOT (hit_source IN (5, 7, 8, 9))
    )
)
SELECT
    traffic_date,
    sitecore_id,
    page_name,
    LOWER(url) AS url,
    COUNT(DISTINCT visits) AS visits,
    SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_views,
    COUNT(DISTINCT visitor_ID) AS unique_visitors,
    SUM(download_event_indicator) AS download_count,
    SUM(event71_event_indicator) AS download_success_count,
    SUM(social_media_shares_event_indicator) AS social_media_shares_count,
    SUM(non_social_share_event_indicator) AS non_social_share_count,
    SUM(scroll_milestone_event_indicator) AS scroll_milestone_count,
    SUM(generic_event_event_indicator) AS generic_event_count,
    SUM(most_popular_clicks_event_indicator) AS most_popular_clicks_count,
    SUM(related_content_clicks_event_indicator) AS related_content_clicks_count,
    SUM(latest_thinking_clicks_event_indicator) AS latest_thinking_clicks_count,
    SUM(email_a_colleague_event_indicator) AS email_a_colleague_count,
    SUM(download_the_full_issue_event_indicator) AS download_the_full_issue_count
FROM web_hit_filtered
GROUP BY traffic_date, sitecore_id, page_name, LOWER(url)
HAVING SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) > 0
