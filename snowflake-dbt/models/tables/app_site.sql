{{ config(materialized='table') }}

select
  cast(null as number) as sitecore_key,
  cast(null as varchar) as sitecore_evar_id,
  cast(null as varchar) as dt
where 1 = 0