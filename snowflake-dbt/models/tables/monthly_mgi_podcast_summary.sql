{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as sitecore_id,
  cast(null as varchar) as title_text,
  cast(null as number) as podcast_play_visitor,
  cast(null as number) as podcast_complete_visitor
where 1 = 0