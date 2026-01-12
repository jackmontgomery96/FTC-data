{{ config(materialized='table') }}

select
  cast(null as number) as practice_id,
  cast(null as varchar) as practice_name,
  cast(null as varchar) as practice_slug,
  cast(null as varchar) as dt
where 1 = 0