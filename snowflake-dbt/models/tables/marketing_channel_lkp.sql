{{ config(materialized='table') }}

select
  cast(null as number) as channel_id,
  cast(null as varchar) as channel_name,
  cast(null as varchar) as source
where 1 = 0