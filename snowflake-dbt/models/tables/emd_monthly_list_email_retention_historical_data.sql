{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as subscription_list,
  cast(null as number) as new_subscribers,
  cast(null as number) as m0_engaged,
  cast(null as number) as m1_engaged,
  cast(null as number) as m2_engaged,
  cast(null as number) as m3_engaged,
  cast(null as number) as m4_engaged,
  cast(null as number) as m5_engaged,
  cast(null as number) as m6_engaged,
  cast(null as number) as m7_engaged,
  cast(null as number) as m8_engaged,
  cast(null as number) as m9_engaged,
  cast(null as number) as m10_engaged,
  cast(null as number) as m11_engaged,
  cast(null as number) as m12_engaged
where 1 = 0