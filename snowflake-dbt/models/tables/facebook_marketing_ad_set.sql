{{ config(materialized='table') }}

select
  cast(null as varchar) as ad_set_id,
  cast(null as varchar) as native_ad_set_id,
  cast(null as varchar) as native_campaign_id,
  cast(null as varchar) as native_account_id,
  cast(null as varchar) as company_id,
  cast(null as varchar) as social_platform_id,
  cast(null as varchar) as native_ad_set_status,
  cast(null as varchar) as daily_budget,
  cast(null as varchar) as lifetime_budget,
  cast(null as varchar) as start_time,
  cast(null as varchar) as end_time,
  cast(null as varchar) as currency,
  cast(null as varchar) as name,
  cast(null as varchar) as created_time,
  cast(null as varchar) as objective,
  cast(null as varchar) as campaign_name
where 1 = 0