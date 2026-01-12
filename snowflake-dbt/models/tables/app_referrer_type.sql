{{ config(materialized='table') }}

select
  cast(null as number) as referrer_type_id,
  cast(null as varchar) as referrer_type,
  cast(null as varchar) as referrer_type_name
where 1 = 0