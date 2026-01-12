{{ config(materialized='table') }}

select
  cast(null as varchar) as type,
  cast(null as varchar) as sitecore_id,
  cast(null as varchar) as email_send_date,
  cast(null as varchar) as tag_m_text,
  cast(null as varchar) as category_name,
  cast(null as varchar) as subject_line_text,
  cast(null as varchar) as article_title,
  cast(null as number) as article_click_count,
  cast(null as number) as article_unique_click_count,
  cast(null as number) as deliver_count,
  cast(null as number) as unique_deliver_count,
  cast(null as number) as open_count,
  cast(null as number) as unique_open_count,
  cast(null as number) as click_count,
  cast(null as number) as unique_click_count,
  cast(null as varchar) as sf_load_date
where 1 = 0