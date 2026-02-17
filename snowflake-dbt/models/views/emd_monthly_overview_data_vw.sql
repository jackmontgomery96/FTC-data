{{ config(materialized='view') }}

SELECT
    master.year,
    master.month,
    i.new_inactive_subscriber_count AS inactive_subscribers,
    ei.new_inactive_subscriber_count AS email_inactive_subscribers,
    m.total_mailable_count,
    r.fully_registered_count,
    r.new_subscription_count,
    (r.fully_registered_count + r.new_subscription_count) AS new_subscribers,
    e.engaged_subscribers AS email_engaged_subscribers,
    c.email_churned_subscribers,
    ea.email_active_subscriber_count AS Email_active_subscriber,
    ea.Email_new_active_subscriber_count AS Email_new_active_subscriber,
    a.active_subscriber_count AS active_subscriber,
    a.new_active_subscriber_count AS new_active_subscriber,
    CASE 
        WHEN a.active_subscriber_count > 0 
        THEN ROUND(
            ((CAST((r.fully_registered_count + r.new_subscription_count) - c.email_churned_subscribers AS DOUBLE) 
             / CAST(a.active_subscriber_count AS DOUBLE)) * 100), 2
        )
        ELSE NULL 
    END AS sub_net_growth_rate
FROM {{ ref('emd_monthly_file_dates_table') }} master
LEFT JOIN emd_monthly_inactive_historical_data i
    ON master.year = i.year 
    AND master.month = i.month_number
LEFT JOIN emd_monthly_mailable_historical_data m
    ON master.year = m.year 
    AND master.month = m.month_number
LEFT JOIN emd_monthly_new_subscr_full_registration_historical_data r
    ON master.year = r.year 
    AND master.month = r.month_number
LEFT JOIN emd_monthly_engaged_historical_data e
    ON master.year = e.year 
    AND master.month = e.month_number
LEFT JOIN emd_monthly_churned_historical_data c
    ON master.year = c.year 
    AND master.month = c.month_number
LEFT JOIN emd_monthly_email_active_historical_data ea
    ON master.year = ea.year 
    AND master.month = ea.month_number
LEFT JOIN emd_monthly_active_historical_data a
    ON master.year = a.year 
    AND master.month = a.month_number
LEFT JOIN emd_monthly_email_inactive_historical_data ei
    ON master.year = ei.year 
    AND master.month = ei.month_number
