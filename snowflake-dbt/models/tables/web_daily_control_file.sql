{{ config(materialized='table') }}

select
  cast(null as timestamp) as executed_date,
  cast(null as number) as time,
  cast(null as varchar) as load_type,
  cast(null as varchar) as dt
where 1 = 0