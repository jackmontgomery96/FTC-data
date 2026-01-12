{{ config(materialized='table') }}

select
  cast(null as varchar) as screen_name,
  cast(null as varchar) as random_sid_id
where 1 = 0