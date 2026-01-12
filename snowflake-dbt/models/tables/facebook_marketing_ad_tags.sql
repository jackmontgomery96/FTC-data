{{ config(materialized='table') }}

select
  cast(null as varchar) as ad_id,
  cast(null as varchar) as tag
where 1 = 0