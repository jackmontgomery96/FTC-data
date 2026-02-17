{{ config(materialized='view') }}

SELECT
    traffic_date,
    office_name,
    url_text,
    page_type,
    office_traffic_type,
    page_name,
    page_view_count,
    visitor_count,
    visit_count,
    total_time_spent_count
FROM office_top_pages_vw
WHERE traffic_date IN (
    SELECT DISTINCT date
    FROM web_load_control_file
)

UNION

SELECT
    date AS traffic_date,
    office AS office_name,
    url AS url_text,
    page_type AS page_type,
    traffic_type AS office_traffic_type,
    page_name AS page_name,
    page_views AS page_view_count,
    unique_visitors AS visitor_count,
    visits AS visit_count,
    total_time_spent AS total_time_spent_count
FROM productinsights_office_top_pages
WHERE NOT (
    date IN (
        SELECT DISTINCT date
        FROM web_load_control_file
    )
)
