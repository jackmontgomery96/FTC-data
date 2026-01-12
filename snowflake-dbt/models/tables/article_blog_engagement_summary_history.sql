{{ config(materialized='table') }}

select
  cast(null as varchar) as source_name,
  cast(null as varchar) as sitecore_id,
  cast(null as number) as visitor_count,
  cast(null as number) as time_spent
where 1 = 0