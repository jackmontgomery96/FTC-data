{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month,
  cast(null as varchar) as business_function_identifier,
  cast(null as varchar) as subscription_list,
  cast(null as number) as full_registered_count,
  cast(null as number) as subscribed_only_count
where 1 = 0