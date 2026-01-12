{{ config(materialized='table') }}

select
  cast(null as varchar) as content_id,
  cast(null as varchar) as url,
  cast(null as varchar) as url_expanded,
  cast(null as varchar) as utm_param_source,
  cast(null as varchar) as utm_param_medium,
  cast(null as varchar) as utm_param_campaign,
  cast(null as varchar) as utm_param_term,
  cast(null as varchar) as utm_param_content
where 1 = 0