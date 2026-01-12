{{ config(materialized='table') }}

select
  cast(null as timestamp) as created_dt,
  cast(null as varchar) as package_name,
  cast(null as varchar) as language,
  cast(null as number) as daily_device_installs,
  cast(null as number) as daily_device_uninstalls,
  cast(null as number) as daily_device_upgrades,
  cast(null as number) as total_user_installs,
  cast(null as number) as daily_user_installs,
  cast(null as number) as daily_user_uninstalls,
  cast(null as number) as active_device_installs,
  cast(null as number) as install_events,
  cast(null as number) as update_events,
  cast(null as number) as uninstall_events,
  cast(null as varchar) as etl_name,
  cast(null as timestamp) as etl_runtime,
  cast(null as timestamp) as etl_load_date
where 1 = 0