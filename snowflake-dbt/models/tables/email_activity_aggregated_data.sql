{{ config(materialized='table') }}

select
  cast(null as varchar) as message_identifier,
  cast(null as varchar) as deployment_identifier,
  cast(null as varchar) as action_type_name,
  cast(null as varchar) as link_url_with_parameter_text,
  cast(null as number) as count_click_customer_key,
  cast(null as number) as count_open_customer_key,
  cast(null as number) as count_deliver_customer_key,
  cast(null as number) as distinct_click_customer_key,
  cast(null as number) as distinct_open_customer_key,
  cast(null as number) as distinct_deliver_customer_key,
  cast(null as number) as article_click_customer_key,
  cast(null as number) as distinct_article_click_customer_key
where 1 = 0