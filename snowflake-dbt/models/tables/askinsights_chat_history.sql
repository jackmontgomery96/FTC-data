{{ config(materialized='table') }}

select
  cast(null as varchar) as user_id,
  cast(null as timestamp) as timestamp,
  cast(null as varchar) as question,
  cast(null as varchar) as response,
  cast(null as varchar) as explanation,
  cast(null as varchar) as chart_data
where 1 = 0