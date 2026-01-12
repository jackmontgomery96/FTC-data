{{ config(materialized='table') }}

select
  cast(null as number) as page_view_count,
  cast(null as varchar) as sitecore_id,
  cast(null as varchar) as source,
  cast(null as number) as unique_visitor_count,
  cast(null as varchar) as visit_ref_domain,
  cast(null as varchar) as week_begin_date
where 1 = 0