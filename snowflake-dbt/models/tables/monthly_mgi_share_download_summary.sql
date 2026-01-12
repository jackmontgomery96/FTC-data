{{ config(materialized='table') }}

select
  cast(null as varchar) as source,
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as sitecore_id,
  cast(null as varchar) as url,
  cast(null as varchar) as title,
  cast(null as number) as print_count,
  cast(null as number) as download_success_count,
  cast(null as number) as download_attempt_count,
  cast(null as number) as social_media_shares_count,
  cast(null as number) as email_share_count
where 1 = 0