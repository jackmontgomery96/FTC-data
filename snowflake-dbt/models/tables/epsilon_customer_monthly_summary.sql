{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as number) as active_subscriber_count,
  cast(null as number) as new_active_subscriber_count,
  cast(null as number) as active_mature_subscriber_count,
  cast(null as number) as new_inactive_subscriber_count
where 1 = 0