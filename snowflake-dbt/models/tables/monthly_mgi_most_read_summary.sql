{{ config(materialized='table') }}

select
  cast(null as varchar) as source,
  cast(null as number) as traffic_year,
  cast(null as number) as traffic_month,
  cast(null as varchar) as section,
  cast(null as varchar) as sitecore_id,
  cast(null as varchar) as title,
  cast(null as varchar) as url,
  cast(null as varchar) as pub_date,
  cast(null as number) as total_visitors,
  cast(null as number) as visitor_level_scroll_visitor_count,
  cast(null as number) as visitor_level_total_time_spent,
  cast(null as number) as visitor_level_download_success_count,
  cast(null as number) as visitor_level_download_attempt_count
where 1 = 0