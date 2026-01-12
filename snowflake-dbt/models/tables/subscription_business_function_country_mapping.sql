{{ config(materialized='table') }}

select
  cast(null as number) as id,
  cast(null as varchar) as type,
  cast(null as varchar) as description,
  cast(null as varchar) as code,
  cast(null as varchar) as isactive,
  cast(null as varchar) as createddate
where 1 = 0