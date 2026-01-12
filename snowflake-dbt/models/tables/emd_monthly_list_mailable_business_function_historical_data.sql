{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as subscription,
  cast(null as varchar) as business_function_identifier,
  cast(null as number) as monthly_mailable_count
where 1 = 0