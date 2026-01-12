{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as date) as date,
  cast(null as number) as total_reader_count,
  cast(null as number) as total_read_count,
  cast(null as number) as web_reader_count,
  cast(null as number) as app_reader_count,
  cast(null as number) as web_read_count,
  cast(null as number) as app_read_count
where 1 = 0