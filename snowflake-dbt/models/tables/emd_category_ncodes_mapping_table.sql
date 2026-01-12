{{ config(materialized='table') }}

select
  cast(null as varchar) as category_name,
  cast(null as varchar) as ncodes
where 1 = 0