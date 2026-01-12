{{ config(materialized='table') }}

select
  cast(null as varchar) as source,
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as sitecore_id,
  cast(null as varchar) as video_evar_name,
  cast(null as number) as video_start_visitor_count,
  cast(null as number) as video_complete_visitor_count
where 1 = 0