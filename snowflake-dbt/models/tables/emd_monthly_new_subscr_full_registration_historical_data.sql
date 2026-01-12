{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as number) as fully_registered_count,
  cast(null as number) as new_subscription_count
where 1 = 0