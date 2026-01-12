{{ config(materialized='table') }}

select
  cast(null as number) as organization_domain_reference_dl_key,
  cast(null as varchar) as account_identifier,
  cast(null as varchar) as domain_name,
  cast(null as number) as organization_account_dl_key,
  cast(null as number) as client_opportunity_map_indicator,
  cast(null as varchar) as etl_load_timestamp,
  cast(null as number) as etl_batch_identifier
where 1 = 0