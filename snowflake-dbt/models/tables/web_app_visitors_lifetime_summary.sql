{{ config(materialized='table') }}

select
  cast(null as varchar) as source_name,
  cast(null as varchar) as sitecore_id,
  cast(null as number) as visitor_count,
  cast(null as number) as scroll_30_percent_visitor_count,
  cast(null as date) as etl_load_date
where 1 = 0