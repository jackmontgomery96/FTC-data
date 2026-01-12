{{ config(materialized='table') }}

select
  cast(null as number) as quarter,
  cast(null as varchar) as end_date,
  cast(null as varchar) as sitecore_id,
  cast(null as number) as scroll_total_time_spent,
  cast(null as number) as year,
  cast(null as varchar) as start_date
where 1 = 0