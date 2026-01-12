{{ config(materialized='table') }}

select
  cast(null as number) as mobile_device_id,
  cast(null as varchar) as mobile_device_name,
  cast(null as varchar) as dt
where 1 = 0