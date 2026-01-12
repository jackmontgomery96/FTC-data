{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as subscription,
  cast(null as number) as new_full_registration,
  cast(null as number) as new_subscriptions
where 1 = 0