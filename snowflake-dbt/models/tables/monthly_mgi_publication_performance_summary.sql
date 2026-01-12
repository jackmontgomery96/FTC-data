{{ config(materialized='table') }}

select
  cast(null as varchar) as source,
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as number) as unique_visitor_count,
  cast(null as number) as download_success_count,
  cast(null as number) as download_attempt_count,
  cast(null as number) as page_view_count
where 1 = 0