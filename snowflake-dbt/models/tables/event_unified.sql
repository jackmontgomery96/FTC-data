{{ config(materialized='table') }}

select
  cast(null as varchar) as event_id,
  cast(null as varchar) as source,
  cast(null as varchar) as event_status,
  cast(null as timestamp) as event_start_date,
  cast(null as timestamp) as event_end_date,
  cast(null as varchar) as event_name,
  cast(null as varchar) as region,
  cast(null as varchar) as country,
  cast(null as varchar) as event_format,
  cast(null as varchar) as event_organizer,
  cast(null as timestamp) as etl_load_date
where 1 = 0