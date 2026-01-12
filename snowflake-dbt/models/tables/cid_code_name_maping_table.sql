{{ config(materialized='table') }}

select
  cast(null as varchar) as param_name,
  cast(null as varchar) as cid_name,
  cast(null as varchar) as cid_code
where 1 = 0