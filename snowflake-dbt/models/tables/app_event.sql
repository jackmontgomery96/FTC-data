{{ config(materialized='table') }}

select
  cast(null as number) as event_id,
  cast(null as varchar) as event_name
where 1 = 0