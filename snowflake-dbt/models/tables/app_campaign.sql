{{ config(materialized='table') }}

select
  cast(null as number) as campaign_id,
  cast(null as varchar) as campaign_name,
  cast(null as varchar) as dt
where 1 = 0