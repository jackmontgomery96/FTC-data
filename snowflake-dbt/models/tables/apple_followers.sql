{{ config(materialized='table') }}

select
  cast(null as number) as podcast_id,
  cast(null as number) as followers,
  cast(null as varchar) as till_date,
  cast(null as number) as un_followers,
  cast(null as date) as etl_load_date
where 1 = 0