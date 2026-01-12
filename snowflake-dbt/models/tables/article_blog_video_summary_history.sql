{{ config(materialized='table') }}

select
  cast(null as varchar) as source_name,
  cast(null as varchar) as sitecore_id,
  cast(null as varchar) as video_name,
  cast(null as number) as video_start_count,
  cast(null as number) as video_25_complete_count,
  cast(null as number) as video_50_complete_count,
  cast(null as number) as video_75_complete_count,
  cast(null as number) as video_complete_count
where 1 = 0