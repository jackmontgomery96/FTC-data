{{ config(materialized='table') }}

select
  cast(null as varchar) as list,
  cast(null as varchar) as ncodes,
  cast(null as varchar) as business_function
where 1 = 0