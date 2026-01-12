{{ config(materialized='table') }}

select
  cast(null as timestamp) as created_dt,
  cast(null as varchar) as package_name,
  cast(null as varchar) as country_region,
  cast(null as number) as total_store_acquisitions,
  cast(null as varchar) as etl_name,
  cast(null as timestamp) as etl_runtime,
  cast(null as timestamp) as etl_load_date
where 1 = 0