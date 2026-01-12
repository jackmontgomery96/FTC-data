{{ config(materialized='table') }}

select
  cast(null as varchar) as sitecore_id,
  cast(null as varchar) as full_page_url,
  cast(null as varchar) as site_section3,
  cast(null as varchar) as practice,
  cast(null as varchar) as title,
  cast(null as varchar) as description,
  cast(null as varchar) as content_type_name,
  cast(null as varchar) as display_date,
  cast(null as varchar) as standard_image_alt,
  cast(null as varchar) as standard_image_src,
  cast(null as varchar) as mckinsey_industry_practices,
  cast(null as varchar) as created_date,
  cast(null as varchar) as updated_date,
  cast(null as varchar) as html_body,
  cast(null as varchar) as etl_load_date,
  cast(null as varchar) as best_guess_publication_date
where 1 = 0