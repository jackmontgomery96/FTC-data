{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month,
  cast(null as date) as month_start_date,
  cast(null as date) as month_end_date,
  cast(null as number) as file_date,
  cast(null as varchar) as source_name
where 1 = 0