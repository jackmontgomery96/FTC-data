{{ config(materialized='table') }}

select
  cast(null as varchar) as visitor_id,
  cast(null as varchar) as user_identifier
where 1 = 0