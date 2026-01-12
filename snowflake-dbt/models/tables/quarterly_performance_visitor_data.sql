{{ config(materialized='table') }}

select
  cast(null as number) as unique_30_percent_visitor_count,
  cast(null as varchar) as abbreviate_standard_practice_name,
  cast(null as number) as page_view_count,
  cast(null as varchar) as end_date,
  cast(null as varchar) as start_date,
  cast(null as varchar) as sitecore_id,
  cast(null as varchar) as content_type,
  cast(null as number) as unique_visitor_count,
  cast(null as varchar) as article_type,
  cast(null as varchar) as title_text,
  cast(null as varchar) as url_text,
  cast(null as varchar) as by_author_text,
  cast(null as varchar) as standard_practice_name,
  cast(null as varchar) as sitecore_source_name,
  cast(null as varchar) as publication_date,
  cast(null as varchar) as source_name,
  cast(null as number) as year,
  cast(null as number) as quarter
where 1 = 0