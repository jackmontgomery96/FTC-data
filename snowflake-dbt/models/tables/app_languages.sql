{{ config(materialized='table') }}

select
  cast(null as number) as languages_id,
  cast(null as varchar) as languages_name
where 1 = 0