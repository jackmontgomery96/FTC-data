{{ config(materialized='table') }}

select
  cast(null as varchar) as podcast_id,
  cast(null as number) as followers_count,
  cast(null as varchar) as followers_date
where 1 = 0