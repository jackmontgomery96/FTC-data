{{ config(materialized='table') }}

select
  cast(null as varchar) as subscription_code,
  cast(null as number) as user_count,
  cast(null as varchar) as load_date,
  cast(null as varchar) as load_datetime
where 1 = 0