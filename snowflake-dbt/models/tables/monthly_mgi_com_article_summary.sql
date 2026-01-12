{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as sitecore_id,
  cast(null as varchar) as title_text,
  cast(null as number) as visitor_count,
  cast(null as number) as page_view_count
where 1 = 0