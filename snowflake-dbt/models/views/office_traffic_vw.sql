{{ config(materialized='view') }}

SELECT 
    dt AS traffic_date,
    Office AS office_name,
    SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count,
    COUNT(DISTINCT visitor_ID) AS visitor_count,
    COUNT(DISTINCT visits) AS visit_count,
    SUM(download_event_indicator) AS download_count,
    SUM(print_event_indicator) AS print_count,
    SUM(most_popular_clicks_event_indicator) AS most_popular_click_count,
    SUM(related_content_clicks_event_indicator) AS related_content_click_count,
    SUM(disrupter_click_event_indicator) AS disruptor_click_count,
    SUM(social_media_shares_event_indicator) AS social_share_count,
    SUM(email_a_colleague_event_indicator) AS email_start_count,
    SUM(contact_us_start_event_indicator) AS contact_us_start_count,
    SUM(contact_us_complete_event_indicator) AS contact_us_complete_count,
    SUM(social_media_clicks_event_indicator) AS social_media_channel_click_count,
    SUM(scroll_milestone_event_indicator) AS scroll_milestone_count,
    SUM(pageTime) AS total_time_spent_count,
    COUNT(DISTINCT CASE WHEN Traffic_Type_Office = 'Overview & Locations' THEN visits ELSE NULL END) AS overview_location_visit_count,
    SUM(CASE WHEN Traffic_Type_Office = 'Overview & Locations' AND post_page_event = 0 THEN 1 ELSE 0 END) AS overview_location_page_view_count,
    COUNT(DISTINCT CASE WHEN Traffic_Type_Office = 'Careers' THEN visits ELSE NULL END) AS careers_visit_count,
    SUM(CASE WHEN Traffic_Type_Office = 'Careers' AND post_page_event = 0 THEN 1 ELSE 0 END) AS careers_page_view_count,
    COUNT(DISTINCT CASE WHEN Traffic_Type_Office = 'People' THEN visits ELSE NULL END) AS people_visit_count,
    SUM(CASE WHEN Traffic_Type_Office = 'People' AND post_page_event = 0 THEN 1 ELSE 0 END) AS people_view_count,
    COUNT(DISTINCT CASE WHEN Traffic_Type_Office NOT IN ('Overview & Locations', 'Careers', 'People') THEN visits ELSE NULL END) AS other_visit_count,
    SUM(CASE WHEN Traffic_Type_Office NOT IN ('Overview & Locations', 'Careers', 'People') AND post_page_event = 0 THEN 1 ELSE 0 END) AS other_page_view_count
FROM office_summary
WHERE office <> '' 
    AND office IS NOT NULL 
    AND currency_type_code = 'USD' 
    AND LOWER(site_section_2_name) <> 'alumni'
GROUP BY dt, Office
