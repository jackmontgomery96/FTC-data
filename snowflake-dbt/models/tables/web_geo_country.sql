{{ config(materialized='table') }}

select
  cast(null as varchar) as geo_country_code,
  cast(null as varchar) as country_name
where 1 = 0