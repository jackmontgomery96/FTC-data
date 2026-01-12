{{ config(materialized='table') }}

select
  cast(null as varchar) as episode_name,
  cast(null as number) as apple_plays,
  cast(null as number) as apple_unique_listners,
  cast(null as number) as spotify_plays,
  cast(null as number) as spotify_unique_listners,
  cast(null as number) as omny_downloads,
  cast(null as number) as mck_plays,
  cast(null as number) as web_reads,
  cast(null as number) as web_download_success,
  cast(null as number) as web_download_attempt,
  cast(null as date) as week_start_date
where 1 = 0