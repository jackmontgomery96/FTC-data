{{ config(materialized='table') }}

select
  cast(null as varchar) as source_name,
  cast(null as varchar) as sitecore_id,
  cast(null as number) as page_view_count,
  cast(null as number) as visit_count,
  cast(null as number) as unique_visitor_count,
  cast(null as number) as download_count,
  cast(null as number) as social_share_count,
  cast(null as number) as email_count,
  cast(null as number) as print_count,
  cast(null as number) as app_page_view_count,
  cast(null as number) as app_visit_count,
  cast(null as number) as app_unique_visitor_count,
  cast(null as number) as app_save_count,
  cast(null as number) as app_share_count
where 1 = 0