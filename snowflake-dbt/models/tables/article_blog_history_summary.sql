{{ config(materialized='table') }}

select
  cast(null as number) as non_direct_page_view_count,
  cast(null as number) as refresh_page_view_count,
  cast(null as number) as total_page_view_count,
  cast(null as number) as print_count,
  cast(null as number) as app_page_view_count,
  cast(null as number) as app_share_count,
  cast(null as number) as direct_page_view_count,
  cast(null as number) as dotcom_visit_count,
  cast(null as number) as download_count,
  cast(null as number) as social_share_count,
  cast(null as number) as email_count,
  cast(null as varchar) as type,
  cast(null as varchar) as sitecore_id,
  cast(null as number) as dotcom_page_view_count,
  cast(null as number) as app_visit_count,
  cast(null as number) as app_save_count,
  cast(null as number) as dotcom_visitor_count,
  cast(null as number) as app_visitor_count
where 1 = 0