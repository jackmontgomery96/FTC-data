{{ config(materialized='table') }}

select
  cast(null as number) as id,
  cast(null as number) as userid,
  cast(null as varchar) as anonymoususerid,
  cast(null as varchar) as articleid,
  cast(null as number) as starrating,
  cast(null as boolean) as isdeleted,
  cast(null as varchar) as language,
  cast(null as timestamp) as createdat,
  cast(null as timestamp) as modifiedat,
  cast(null as timestamp) as etl_load_date,
  cast(null as varchar) as source
where 1 = 0