{{ config(materialized='table') }}

select
  cast(null as varchar) as source_name,
  cast(null as varchar) as user_agent_family,
  cast(null as varchar) as user_agent_major_version,
  cast(null as varchar) as program_name,
  cast(null as varchar) as clip_title,
  cast(null as varchar) as country_name,
  cast(null as varchar) as device_type,
  cast(null as varchar) as os_family,
  cast(null as number) as download_count,
  cast(null as date) as etl_load_date,
  cast(null as varchar) as download_date
where 1 = 0