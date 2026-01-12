{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as category_name,
  cast(null as varchar) as subscription,
  cast(null as varchar) as job_title_name,
  cast(null as number) as deliver_count,
  cast(null as number) as open_count,
  cast(null as number) as click_count,
  cast(null as number) as click_rate,
  cast(null as number) as open_rate,
  cast(null as number) as click_to_open_rate
where 1 = 0