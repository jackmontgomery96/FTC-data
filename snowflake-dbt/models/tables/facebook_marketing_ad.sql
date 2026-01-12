{{ config(materialized='table') }}

select
  cast(null as varchar) as ad_id,
  cast(null as varchar) as created_time,
  cast(null as varchar) as native_creative_id,
  cast(null as varchar) as native_ad_id,
  cast(null as varchar) as native_ad_set_id,
  cast(null as varchar) as native_campaign_id,
  cast(null as varchar) as native_account_id,
  cast(null as varchar) as company_id,
  cast(null as varchar) as social_platform_id,
  cast(null as varchar) as body,
  cast(null as varchar) as ad_set_name,
  cast(null as varchar) as campaign_name,
  cast(null as varchar) as currency,
  cast(null as varchar) as objective,
  cast(null as varchar) as native_ad_manager_url,
  cast(null as varchar) as native_ad_status,
  cast(null as varchar) as native_ad_type,
  cast(null as varchar) as native_url,
  cast(null as varchar) as target_url
where 1 = 0