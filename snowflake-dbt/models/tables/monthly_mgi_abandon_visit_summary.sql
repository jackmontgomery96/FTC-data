{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as number) as total_visits,
  cast(null as number) as bounce_visit
where 1 = 0