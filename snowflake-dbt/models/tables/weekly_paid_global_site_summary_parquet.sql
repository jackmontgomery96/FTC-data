{{ config(materialized='table') }}

select
  cast(null as number) as page_view_count,
  cast(null as varchar) as source,
  cast(null as number) as unique_visitor_count,
  cast(null as varchar) as week_begin_date
where 1 = 0