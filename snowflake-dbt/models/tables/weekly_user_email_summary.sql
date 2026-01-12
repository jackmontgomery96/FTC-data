{{ config(materialized='table') }}

select
  cast(null as varchar) as email_count,
  cast(null as varchar) as load_date
where 1 = 0