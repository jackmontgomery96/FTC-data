{{ config(materialized='table') }}

select
  cast(null as varchar) as hitvisitors,
  cast(null as varchar) as hitvisits,
  cast(null as number) as page_view,
  cast(null as varchar) as prior52_week_sequence_number,
  cast(null as number) as sequence_number,
  cast(null as varchar) as source,
  cast(null as varchar) as week_begin_date
where 1 = 0