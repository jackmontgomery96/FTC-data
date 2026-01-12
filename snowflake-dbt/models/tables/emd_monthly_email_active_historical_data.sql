{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as number) as email_active_subscriber_count,
  cast(null as number) as email_new_active_subscriber_count
where 1 = 0