{{ config(materialized='table') }}

select
  cast(null as varchar) as date,
  cast(null as varchar) as office,
  cast(null as number) as page_views,
  cast(null as number) as unique_visitors,
  cast(null as number) as visits,
  cast(null as number) as downloads,
  cast(null as number) as prints,
  cast(null as number) as most_popular_clicks,
  cast(null as number) as related_content_clicks,
  cast(null as number) as disruptor_clicks,
  cast(null as number) as social_shares,
  cast(null as number) as email_starts,
  cast(null as number) as contact_us_starts,
  cast(null as number) as contact_us_completes,
  cast(null as number) as social_media_channel_clicks,
  cast(null as number) as scroll_milestones,
  cast(null as number) as total_time_spent,
  cast(null as number) as overview_location_visits,
  cast(null as number) as overview_location_page_views,
  cast(null as number) as careers_visits,
  cast(null as number) as careers_page_views,
  cast(null as number) as people_visits,
  cast(null as number) as people_page_views,
  cast(null as number) as other_visits,
  cast(null as number) as other_page_views
where 1 = 0