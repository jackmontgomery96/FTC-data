{{ config(materialized='table') }}

select
  cast(null as varchar) as social_platform_id,
  cast(null as varchar) as company_id,
  cast(null as varchar) as title
where 1 = 0