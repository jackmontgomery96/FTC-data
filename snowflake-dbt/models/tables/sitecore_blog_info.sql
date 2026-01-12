{{ config(materialized='table') }}

select
  cast(null as varchar) as sitecore_identifier,
  cast(null as varchar) as blog_title_text,
  cast(null as varchar) as blog_path_text,
  cast(null as varchar) as sitesection3_text,
  cast(null as varchar) as blog_url_text,
  cast(null as varchar) as blog_instance_identifier,
  cast(null as varchar) as blog_instance_name,
  cast(null as varchar) as create_by_name,
  cast(null as varchar) as create_date,
  cast(null as varchar) as update_by_name,
  cast(null as varchar) as update_date,
  cast(null as varchar) as display_date,
  cast(null as varchar) as authors_text,
  cast(null as varchar) as tags_text,
  cast(null as varchar) as blog_content_type,
  cast(null as varchar) as blog_body_text,
  cast(null as varchar) as blog_description_text,
  cast(null as varchar) as blog_practice_name,
  cast(null as varchar) as hero_image_description,
  cast(null as varchar) as hero_image_source_path,
  cast(null as varchar) as etl_load_date
where 1 = 0