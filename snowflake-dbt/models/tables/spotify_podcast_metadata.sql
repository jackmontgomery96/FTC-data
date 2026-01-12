{{ config(materialized='table') }}

select
  cast(null as varchar) as podcast_id,
  cast(null as varchar) as podcast_name,
  cast(null as varchar) as podcast_language,
  cast(null as varchar) as podcast_url,
  cast(null as varchar) as podcast_releasedate,
  cast(null as number) as totalepisodes,
  cast(null as boolean) as published,
  cast(null as varchar) as publisher,
  cast(null as varchar) as episode_name,
  cast(null as varchar) as episode_id,
  cast(null as varchar) as episode_url,
  cast(null as varchar) as episode_releasedate,
  cast(null as varchar) as episode_language,
  cast(null as number) as duration
where 1 = 0