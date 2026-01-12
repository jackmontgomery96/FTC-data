{{ config(materialized='table') }}

select
  cast(null as number) as country_id,
  cast(null as varchar) as country_name
where 1 = 0