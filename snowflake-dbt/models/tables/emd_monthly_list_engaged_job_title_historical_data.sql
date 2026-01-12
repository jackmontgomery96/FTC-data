{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as job_title_name,
  cast(null as varchar) as category_name,
  cast(null as number) as engaged_subscribers
where 1 = 0