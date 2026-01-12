{{ config(materialized='table') }}

select
  cast(null as number) as plugins_id,
  cast(null as varchar) as plugins_name
where 1 = 0