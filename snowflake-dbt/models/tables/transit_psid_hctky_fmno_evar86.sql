{{ config(materialized='table') }}

select
  cast(null as varchar) as visitor_id,
  cast(null as varchar) as final_identifier,
  cast(null as varchar) as identifier_source
where 1 = 0