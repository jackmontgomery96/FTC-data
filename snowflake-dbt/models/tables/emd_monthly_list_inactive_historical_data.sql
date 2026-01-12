{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as subscription,
  cast(null as number) as new_inactive_subscriber_count
where 1 = 0