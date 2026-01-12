{{ config(materialized='table') }}

select
  cast(null as varchar) as source_name,
  cast(null as varchar) as sitecore_id,
  cast(null as number) as direct_page_view_count,
  cast(null as number) as non_direct_page_view_count,
  cast(null as number) as refresh_page_view_count,
  cast(null as number) as total_page_view_count
where 1 = 0