{{ config(materialized='table') }}

select
  cast(null as number) as profile_id,
  cast(null as varchar) as profile_url,
  cast(null as varchar) as person_full_name,
  cast(null as varchar) as office_slug,
  cast(null as varchar) as practice_slug,
  cast(null as varchar) as person_key,
  cast(null as varchar) as delete_flag,
  cast(null as varchar) as dl_creation_date
where 1 = 0