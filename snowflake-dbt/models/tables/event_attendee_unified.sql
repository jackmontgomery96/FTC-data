{{ config(materialized='table') }}

select
  cast(null as varchar) as attendee_id,
  cast(null as varchar) as event_id,
  cast(null as varchar) as source,
  cast(null as varchar) as rsvp_status,
  cast(null as timestamp) as rsvp_date,
  cast(null as varchar) as parent_contact_id,
  cast(null as varchar) as attendee_first_name,
  cast(null as varchar) as attendee_last_name,
  cast(null as varchar) as job_title,
  cast(null as varchar) as job_level_standardized,
  cast(null as varchar) as company,
  cast(null as varchar) as attendee_email_address,
  cast(null as timestamp) as etl_load_date
where 1 = 0