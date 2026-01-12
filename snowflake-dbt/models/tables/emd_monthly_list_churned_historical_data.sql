{{ config(materialized='table') }}

select
  cast(null as number) as year,
  cast(null as number) as month_number,
  cast(null as varchar) as subscription,
  cast(null as number) as unsubscribes,
  cast(null as number) as undelivered_spam_inactive_subscriber_count,
  cast(null as number) as email_churned_subscribers
where 1 = 0