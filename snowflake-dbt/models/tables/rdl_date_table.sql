{{ config(materialized='table') }}

select
  cast(null as number) as row_identifier,
  cast(null as date) as full_date,
  cast(null as varchar) as day_name,
  cast(null as number) as day_of_week,
  cast(null as number) as day_number_in_month,
  cast(null as varchar) as day_name_abbrevated,
  cast(null as varchar) as weekday_identifier,
  cast(null as number) as week_of_the_year,
  cast(null as date) as week_begin_date,
  cast(null as number) as month_number,
  cast(null as varchar) as month_name,
  cast(null as varchar) as month_abbrevated,
  cast(null as number) as quarter,
  cast(null as number) as year,
  cast(null as varchar) as last_day_in_month_identifier
where 1 = 0