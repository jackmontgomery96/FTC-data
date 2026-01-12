{{ config(materialized='table') }}

select
  cast(null as varchar) as report_suite_date,
  cast(null as varchar) as date
where 1 = 0