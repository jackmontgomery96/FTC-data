{{ config(materialized='table') }}

select
  cast(null as varchar) as message_identifier,
  cast(null as varchar) as message_name,
  cast(null as varchar) as tag_m_text,
  cast(null as varchar) as subject_line_text,
  cast(null as varchar) as deployment_identifier,
  cast(null as varchar) as email_send_date,
  cast(null as varchar) as category_name,
  cast(null as varchar) as campaign_name,
  cast(null as varchar) as n_code,
  cast(null as varchar) as notation_name,
  cast(null as number) as rtm_flag
where 1 = 0