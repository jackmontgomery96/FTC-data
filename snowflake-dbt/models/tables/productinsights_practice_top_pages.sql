{{ config(materialized='table') }}

select
  cast(null as varchar) as date,
  cast(null as varchar) as section,
  cast(null as varchar) as url,
  cast(null as varchar) as page_type,
  cast(null as varchar) as traffic_type,
  cast(null as varchar) as page_name,
  cast(null as number) as page_views,
  cast(null as number) as unique_visitors,
  cast(null as number) as visits,
  cast(null as number) as total_time_spent
where 1 = 0