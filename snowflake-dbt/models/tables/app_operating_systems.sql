{{ config(materialized='table') }}

select
  cast(null as varchar) as operating_systems_id,
  cast(null as varchar) as operating_systems_name
where 1 = 0