{{ config(materialized='table') }}

select
  cast(null as varchar) as date,
  cast(null as varchar) as section,
  cast(null as varchar) as country,
  cast(null as varchar) as last_touch_channel,
  cast(null as varchar) as page_type,
  cast(null as varchar) as traffic_type,
  cast(null as number) as page_views,
  cast(null as number) as unique_visitors,
  cast(null as number) as visits,
  cast(null as number) as total_time_spent,
  cast(null as number) as contact_us_starts,
  cast(null as number) as contact_us_completes,
  cast(null as number) as social_media_channel_clicks
where 1 = 0