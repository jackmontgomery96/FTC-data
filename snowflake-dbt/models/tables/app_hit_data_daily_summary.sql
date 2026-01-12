{{ config(materialized='table') }}

select
  cast(null as varchar) as sitecore_evar_id,
  cast(null as number) as page_view_count,
  cast(null as number) as article_page_view_count,
  cast(null as number) as social_share_count,
  cast(null as number) as save_article_count,
  cast(null as date) as etl_load_date,
  cast(null as varchar) as dt
where 1 = 0