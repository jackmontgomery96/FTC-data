{{ config(materialized='table') }}

select
  cast(null as number) as sequence_number,
  cast(null as number) as prior12_month_sequence_number,
  cast(null as varchar) as source,
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as number) as unique_visitor_count
where 1 = 0