{{ config(materialized='view') }}

SELECT *
FROM
  (
   SELECT
     us.user_identifier
   , us.first_name
   , us.last_name
   , us.job_title_name
   , us.last_login_at_date
   , us.email_text
   , us.subscription_text
   , (CASE WHEN ((subscription_text IS NULL) OR (subscription_text = '')) THEN 0 ELSE ((LENGTH(subscription_text) - LENGTH(REPLACE(subscription_text, ',', ''))) + 1) END) AS number_of_subscription
   , us.subscription_text AS subscription_names  -- Use subscription_text directly
   , us.global_opt_out_indicator
   , us.global_opt_out_at_date
   , us.source_name
   , us.company_name
   , us.alumni_indicator
   , us.register_indicator
   , substr(us.register_at_date, 1, 10) AS register_at_date
   , substr(us.subscribe_at_date, 1, 10) AS subscribe_at_date
   , substr(us.update_datetime, 1, 10) AS update_at_date
   , uea.auditee_identifier
   , uea.client_identifier
   , uea.event_text
   , us.etl_load_timestamp AS us_etl_load_timestamp
   , uea.etl_load_timestamp AS ea_etl_load_timestamp
   , us.etl_batch_identifier AS us_etl_batch_identifier
   , row_number() OVER (PARTITION BY us.user_identifier ORDER BY us.etl_batch_identifier DESC) AS r
   FROM
     ({{ ref('user_subscription') }} us
   LEFT JOIN {{ ref('user_event_audit') }} uea ON (us.user_identifier = uea.auditee_identifier))
) 
WHERE (r = 1)
