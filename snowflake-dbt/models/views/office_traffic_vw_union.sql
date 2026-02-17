{{ config(materialized='view') }}

SELECT
    traffic_date,
    office_name,
    page_view_count,
    visitor_count,
    visit_count,
    download_count,
    print_count,
    most_popular_click_count,
    related_content_click_count,
    disruptor_click_count,
    social_share_count,
    email_start_count,
    contact_us_start_count,
    contact_us_complete_count,
    social_media_channel_click_count,
    scroll_milestone_count,
    total_time_spent_count,
    overview_location_visit_count,
    overview_location_page_view_count,
    careers_visit_count,
    careers_page_view_count,
    people_visit_count,
    people_view_count,
    other_visit_count,
    other_page_view_count
FROM {{ ref('office_traffic_vw') }}
WHERE traffic_date IN (
    SELECT DISTINCT date
    FROM {{ ref('web_load_control_file') }}
)

UNION

SELECT
    date AS traffic_date,
    office AS office_name,
    page_views AS page_view_count,
    unique_visitors AS visitor_count,
    visits AS visit_count,
    downloads AS download_count,
    prints AS print_count,
    most_popular_clicks AS most_popular_click_count,
    related_content_clicks AS related_content_click_count,
    disruptor_clicks AS disruptor_click_count,
    social_shares AS social_share_count,
    email_starts AS email_start_count,
    contact_us_starts AS contact_us_start_count,
    contact_us_completes AS contact_us_complete_count,
    social_media_channel_clicks AS social_media_channel_click_count,
    scroll_milestones AS scroll_milestone_count,
    total_time_spent AS total_time_spent_count,
    overview_location_visits AS overview_location_visit_count,
    overview_location_page_views AS overview_location_page_view_count,
    careers_visits AS careers_visit_count,
    careers_page_views AS careers_page_view_count,
    people_visits AS people_visit_count,
    people_page_views AS people_page_view_count,
    other_visits AS other_visit_count,
    other_page_views AS other_page_view_count
FROM {{ ref('productinsights_office_traffic') }}
WHERE NOT (
    date IN (
        SELECT DISTINCT date
        FROM {{ ref('web_load_control_file') }}
    )
)
