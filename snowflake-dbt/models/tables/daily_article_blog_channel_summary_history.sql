{{ config(materialized='table') }}

select
  cast(null as varchar) as source_name,
  cast(null as varchar) as traffic_date,
  cast(null as varchar) as sitecore_id,
  cast(null as varchar) as last_touch_channel_name,
  cast(null as number) as page_view_count,
  cast(null as number) as visit_count,
  cast(null as number) as visitor_count,
  cast(null as number) as content_view_count
where 1 = 0