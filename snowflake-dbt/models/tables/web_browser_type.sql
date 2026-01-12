{{ config(materialized='table') }}

select
  cast(null as number) as browser_type_id,
  cast(null as varchar) as browser_type_name
where 1 = 0