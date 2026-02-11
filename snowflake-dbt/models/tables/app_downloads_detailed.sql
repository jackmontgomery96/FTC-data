{{ config(materialized='table') }}

select
  cast(null as varchar) as "source type",
  cast(null as varchar) as "source info",
  cast(null as varchar) as campaign,
  cast(null as varchar) as "page type",
  cast(null as varchar) as "page title",
  cast(null as varchar) as "pre-order",
  cast(null as varchar) as territory,
  cast(null as number) as counts,
  cast(null as date) as date,
  cast(null as varchar) as "app name",
  cast(null as number) as "app apple identifier",
  cast(null as varchar) as "download type",
  cast(null as varchar) as "app version",
  cast(null as varchar) as device,
  cast(null as varchar) as "platform version"
where 1 = 0