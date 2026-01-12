{{ config(materialized='table') }}

select
  cast(null as number) as daily_plays_count,
  cast(null as number) as daily_uniquelistenerscount,
  cast(null as float) as totaltimelistened,
  cast(null as varchar) as date,
  cast(null as varchar) as episode,
  cast(null as varchar) as podcast_id,
  cast(null as date) as etl_load_date
where 1 = 0