{{ config(materialized='table') }}

select
  cast(null as number) as color_depth_id,
  cast(null as varchar) as color_depth
where 1 = 0