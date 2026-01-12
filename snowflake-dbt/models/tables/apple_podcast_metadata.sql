{{ config(materialized='table') }}

select
  cast(null as varchar) as podcast_id,
  cast(null as varchar) as podcast_name,
  cast(null as varchar) as episode_id,
  cast(null as varchar) as episode_name,
  cast(null as varchar) as releasedate,
  cast(null as number) as duration,
  cast(null as date) as etl_load_date
where 1 = 0