{{ config(materialized='table') }}

select
  cast(null as timestamp) as created_dt,
  cast(null as varchar) as package_name,
  cast(null as varchar) as traffic_source,
  cast(null as varchar) as search_term,
  cast(null as varchar) as utm_source,
  cast(null as varchar) as utm_campaign,
  cast(null as number) as store_listing_acquisitions,
  cast(null as number) as store_listing_visitors,
  cast(null as float) as store_listing_conversion_rate,
  cast(null as varchar) as etl_name,
  cast(null as timestamp) as etl_runtime,
  cast(null as timestamp) as etl_load_date
where 1 = 0