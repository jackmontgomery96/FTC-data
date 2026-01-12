{{ config(materialized='table') }}

select
  cast(null as varchar) as organization_industry_reference_dl_key,
  cast(null as varchar) as industry_name,
  cast(null as varchar) as industry_slug
where 1 = 0