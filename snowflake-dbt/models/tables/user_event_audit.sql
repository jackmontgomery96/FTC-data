{{ config(materialized='table') }}

select
  cast(null as number) as audit_identifier,
  cast(null as number) as auditor_identifier,
  cast(null as number) as auditee_identifier,
  cast(null as varchar) as request_identifier,
  cast(null as varchar) as client_identifier,
  cast(null as varchar) as event_text,
  cast(null as varchar) as addtitional_comments_text,
  cast(null as varchar) as create_at_date,
  cast(null as varchar) as etl_load_timestamp,
  cast(null as varchar) as sf_load_date
where 1 = 0