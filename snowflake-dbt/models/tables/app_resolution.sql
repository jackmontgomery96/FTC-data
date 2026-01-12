{{ config(materialized='table') }}

select
  cast(null as number) as resolution_id,
  cast(null as varchar) as resolution
where 1 = 0