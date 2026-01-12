{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as engagement_level,
  cast(null as varchar) as subscription,
  cast(null as number) as percentage_of_list,
  cast(null as number) as active_subscribers,
  cast(null as number) as stable,
  cast(null as number) as declining,
  cast(null as number) as increasing,
  cast(null as number) as strongly_declining,
  cast(null as number) as na
where 1 = 0