{{ config(materialized='table') }}

select
  cast(null as varchar) as date,
  cast(null as varchar) as podcast_id,
  cast(null as varchar) as podcast_name,
  cast(null as varchar) as podcast_release_date,
  cast(null as varchar) as episode_id,
  cast(null as varchar) as episode_name,
  cast(null as varchar) as episode_release_date,
  cast(null as number) as duration,
  cast(null as number) as daily_total_plays_0_or_more_s,
  cast(null as number) as lifetime_total_play_0_or_more_s,
  cast(null as number) as daily_total_plays_60s,
  cast(null as number) as lifetime_total_plays_60s,
  cast(null as number) as daily_unique_listeners,
  cast(null as number) as lifetime_unique_listeners,
  cast(null as number) as average_completion_percent,
  cast(null as number) as average_completion_seconds
where 1 = 0