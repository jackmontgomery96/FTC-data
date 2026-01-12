{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as subscription,
  cast(null as number) as active_total,
  cast(null as number) as active_new
where 1 = 0