{{ config(materialized='table') }}

select
  cast(null as varchar) as sitecore_id,
  cast(null as varchar) as end_date,
  cast(null as number) as app_social_share_count,
  cast(null as number) as social_share_count,
  cast(null as number) as total_download_count,
  cast(null as number) as app_save_article_count,
  cast(null as number) as year,
  cast(null as number) as quarter,
  cast(null as varchar) as start_date
where 1 = 0