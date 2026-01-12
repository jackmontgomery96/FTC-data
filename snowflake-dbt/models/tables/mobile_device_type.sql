{{ config(materialized='table') }}

select
  cast(null as number) as device_type_id,
  cast(null as varchar) as device_type
where 1 = 0