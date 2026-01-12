{{ config(materialized='table') }}

select
  cast(null as varchar) as sitecore_id,
  cast(null as number) as page_view_count,
  cast(null as number) as direct_page_view_count,
  cast(null as number) as refreshed_page_view_count,
  cast(null as number) as total_time_spent,
  cast(null as number) as downloads,
  cast(null as number) as prints,
  cast(null as number) as social_shares,
  cast(null as number) as email_shares,
  cast(null as number) as print_success_count,
  cast(null as number) as download_success_count,
  cast(null as number) as save_success_count,
  cast(null as number) as total_download_count,
  cast(null as date) as etl_load_date
where 1 = 0