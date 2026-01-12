{{ config(materialized='table') }}

select
  cast(null as varchar) as source,
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as last_touch_marketing_channel_name,
  cast(null as number) as visitor_count,
  cast(null as varchar) as last_touch_marketi
where 1 = 0