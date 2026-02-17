{{ config(materialized='view') }}

SELECT
    traffic_date,
    office_name,
    country_name,
    last_touch_channel_name,
    page_type,
    office_traffic_type,
    page_view_count,
    visitor_count,
    visit_count,
    total_time_spent_count,
    contact_us_start_count,
    contact_us_complete_count,
    social_media_channel_click_count
FROM office_detail_vw
WHERE traffic_date IN (
    SELECT DISTINCT date
    FROM web_load_control_file
)
UNION
SELECT
    Date AS traffic_date,
    office AS office_name,
    country AS country_name,
    last_touch_channel AS last_touch_channel_name,
    page_type AS page_type,
    traffic_type AS office_traffic_type,
    page_views AS page_view_count,
    unique_visitors AS visitor_count,
    visits AS visit_count,
    total_time_spent AS total_time_spent_count,
    contact_us_starts AS contact_us_start_count,
    contact_us_completes AS contact_us_complete_count,
    social_media_channel_clicks AS social_media_channel_click_count
FROM productinsights_office_detail
WHERE NOT (
    date IN (
        SELECT DISTINCT date
        FROM web_load_control_file
    )
)
