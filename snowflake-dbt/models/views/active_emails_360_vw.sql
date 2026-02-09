{{ config(materialized='view') }}

WITH
  email_activity_cte AS (
    SELECT
      email_address_text,
      customer_key_identifier,
      tag_m_text,
      action_type_name,
      action_timestamp,
      category_name,
      campaign_name,
      n_code,
      subject_line_text,
      user_agent_text,
      organization_identifier,
      device_category_name,
      device_subcategory_name,
      action_event_date
    FROM EMAIL_ACTIVITY_DATA
    WHERE action_event_date >= '2023-01-01'
      AND subject_line_text NOT LIKE '%[#assign%'
  ),

  cpt_data_cte AS (
    SELECT
      email_address_text,
      customer_key_identifier,
      state_name,
      last_open_date,
      first_name,
      last_name,
      join_date,
      global_opt_out_flag_indicator,
      email_channel_opt_out_flag_indicator,
      last_deliver_date,
      email_address_delivery_status,
      email_address_delivery_status_date,
      etl_batch_identifier AS cpt_etl_batch_identifier,
      etl_load_timestamp AS cpt_etl_load_timestamp,
      city_name,
      postal_code,
      country_name,
      date_last_visit_date,
      source_name,
      app_user_indicator,
      is_register_indicator,
      subscribe_date,
      campaign_identifier AS cpt_campaign_identifier,
      last_click_date,
      active_inactive_flag
    FROM CUSTOMER_PROFILE_DATA
    WHERE file_date = (
      SELECT MAX(file_date) FROM CUSTOMER_PROFILE_DATA
    )
  ),

  active_email_ids_cte AS (
    SELECT DISTINCT active_email_ids
    FROM ACTIVE_LATEST_EMAIL_IDS
  ),

  final_data AS (
    SELECT
      ea.email_address_text,
      ea.customer_key_identifier,
      ea.tag_m_text,
      ea.action_type_name,
      ea.action_timestamp,
      ea.category_name,
      ea.campaign_name,
      ea.n_code,
      ea.subject_line_text,
      ea.user_agent_text,
      ea.organization_identifier,
      ea.device_category_name,
      ea.device_subcategory_name,
      cpt.state_name,
      cpt.last_open_date,
      cpt.first_name,
      cpt.last_name,
      cpt.join_date,
      cpt.global_opt_out_flag_indicator,
      cpt.email_channel_opt_out_flag_indicator,
      cpt.last_deliver_date,
      cpt.email_address_delivery_status,
      cpt.email_address_delivery_status_date,
      cpt.cpt_etl_batch_identifier,
      cpt.cpt_etl_load_timestamp,
      cpt.city_name,
      cpt.postal_code,
      cpt.country_name,
      cpt.date_last_visit_date,
      cpt.source_name,
      cpt.app_user_indicator,
      cpt.is_register_indicator,
      cpt.subscribe_date,
      cpt.cpt_campaign_identifier,
      cpt.last_click_date,
      cpt.active_inactive_flag,
      ea.action_event_date,
      ROW_NUMBER() OVER (ORDER BY ea.action_timestamp DESC) AS rn
    FROM email_activity_cte ea
      LEFT JOIN cpt_data_cte cpt ON ea.email_address_text = cpt.email_address_text
      INNER JOIN active_email_ids_cte aei ON ea.email_address_text = aei.active_email_ids
    WHERE ea.email_address_text IS NOT NULL
  )

SELECT *
FROM final_data
WHERE rn <= 100000
