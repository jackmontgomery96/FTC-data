{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as varchar) as month_name,
  cast(null as number) as new_inactive_subscriber_count,
  cast(null as varchar) as year_partition,
  cast(null as varchar) as month_partition
where 1 = 0