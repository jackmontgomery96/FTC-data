{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as n_code,
  cast(null as number) as active_subscriber_count,
  cast(null as number) as mailable_count,
  cast(null as number) as active_new_subscriber_count
where 1 = 0