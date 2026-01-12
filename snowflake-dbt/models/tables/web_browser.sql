{{ config(materialized='table') }}

select
  cast(null as number) as browser_id,
  cast(null as varchar) as browser_name
where 1 = 0