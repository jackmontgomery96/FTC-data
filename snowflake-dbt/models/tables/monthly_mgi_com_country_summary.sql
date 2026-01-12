{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as country_name,
  cast(null as number) as visitors,
  cast(null as number) as pv
where 1 = 0