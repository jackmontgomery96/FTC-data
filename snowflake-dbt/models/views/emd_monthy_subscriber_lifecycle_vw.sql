{{ config(materialized='view') }}

WITH year_month_subscription AS (
    SELECT
        year,
        month_number,
        subscription
    FROM emd_monthly_list_email_active_historical_data
    
    UNION
    
    SELECT
        year,
        month_number,
        subscription
    FROM emd_monthly_list_inactive_historical_data
    
    UNION
    
    SELECT
        year,
        month_number,
        subscription
    FROM emd_monthly_list_email_inactive_historical_data
    
    UNION
    
    SELECT
        year,
        month_number,
        subscription
    FROM emd_monthly_list_mailable_historical_data
    
    UNION
    
    SELECT
        year,
        month_number,
        subscription
    FROM emd_monthly_list_active_historical_data
    
    UNION
    
    SELECT
        year,
        month_number,
        subscription
    FROM emd_monthly_list_subscription_regitration_history_data
    
    UNION
    
    SELECT
        year,
        month_number,
        subscription
    FROM emd_monthly_list_churned_historical_data
    
    UNION
    
    SELECT
        e.year,
        e.month_number,
        n.ncodes AS subscription
    FROM emd_monthly_list_engaged_historical_data e
    LEFT JOIN emd_category_ncodes_mapping_table n 
        ON e.category_name = n.category_name
),

engaged_data AS (
    SELECT
        e.year,
        e.month_number,
        n.ncodes AS subscription,
        SUM(e.engaged_subscribers) AS engaged_subscribers
    FROM emd_monthly_list_engaged_historical_data e
    LEFT JOIN emd_category_ncodes_mapping_table n 
        ON e.category_name = n.category_name
    GROUP BY e.year, e.month_number, n.ncodes
),

ncodes_mapping AS (
    SELECT DISTINCT
        ncodes,
        business_function
    FROM emd_ncodes_mapping_table
)

SELECT
    yms.subscription,
    nc.business_function,
    yms.year,
    yms.month_number,
    SUM(COALESCE(lea.active_total, 0)) AS email_active_subscriber,
    SUM(COALESCE(lea.active_new, 0)) AS new_email_active_subscriber,
    SUM(COALESCE(la.active_subscribers, 0)) AS active_subscribers,
    SUM(COALESCE(la.new_active_subscribers, 0)) AS new_active_subscribers,
    SUM(COALESCE(li.new_inactive_subscriber_count, 0)) AS inactive_subscriber_count,
    SUM(COALESCE(lei.new_inactive_subscriber_count, 0)) AS email_inactive_subscriber_count,
    SUM(COALESCE(lm.monthly_mailable_count, 0)) AS monthly_mailable_count,
    SUM(COALESCE(lsr.new_full_registration, 0)) AS new_full_registration,
    SUM(COALESCE(lsr.new_subscriptions, 0)) AS new_subscriptions,
    SUM(COALESCE(le.engaged_subscribers, 0)) AS engaged_subscribers,
    SUM(COALESCE(ch.email_churned_subscribers, 0)) AS email_churned_subscribers,
    SUM((COALESCE(lsr.new_full_registration, 0) + COALESCE(lsr.new_subscriptions, 0))) AS new_subscribers,
    CASE 
        WHEN SUM(COALESCE(la.active_subscribers, 0)) > 0 
        THEN ROUND(
            ((CAST(SUM(((COALESCE(lsr.new_full_registration, 0) + COALESCE(lsr.new_subscriptions, 0)) - COALESCE(ch.email_churned_subscribers, 0))) AS DOUBLE) 
              / CAST(SUM(COALESCE(la.active_subscribers, 0)) AS DOUBLE)) * 100), 2
        ) 
        ELSE NULL 
    END AS sub_net_growth_rate
FROM year_month_subscription yms
LEFT JOIN emd_monthly_list_email_active_historical_data lea 
    ON yms.year = lea.year 
    AND yms.month_number = lea.month_number 
    AND yms.subscription = lea.subscription
LEFT JOIN emd_monthly_list_inactive_historical_data li 
    ON yms.year = li.year 
    AND yms.month_number = li.month_number 
    AND yms.subscription = li.subscription
LEFT JOIN emd_monthly_list_email_inactive_historical_data lei 
    ON yms.year = lei.year 
    AND yms.month_number = lei.month_number 
    AND yms.subscription = lei.subscription
LEFT JOIN emd_monthly_list_mailable_historical_data lm 
    ON yms.year = lm.year 
    AND yms.month_number = lm.month_number 
    AND yms.subscription = lm.subscription
LEFT JOIN emd_monthly_list_active_historical_data la 
    ON yms.year = la.year 
    AND yms.month_number = la.month_number 
    AND yms.subscription = la.subscription
LEFT JOIN emd_monthly_list_subscription_regitration_history_data lsr 
    ON yms.year = lsr.year 
    AND yms.month_number = lsr.month_number 
    AND yms.subscription = lsr.subscription
LEFT JOIN emd_monthly_list_churned_historical_data ch 
    ON yms.year = ch.year 
    AND yms.month_number = ch.month_number 
    AND yms.subscription = ch.subscription
LEFT JOIN engaged_data le 
    ON yms.year = le.year 
    AND yms.month_number = le.month_number 
    AND yms.subscription = le.subscription
LEFT JOIN ncodes_mapping nc 
    ON yms.subscription = nc.ncodes
WHERE TRIM(COALESCE(nc.business_function, '')) <> ''
GROUP BY nc.business_function, yms.year, yms.month_number, yms.subscription
ORDER BY yms.year ASC, yms.month_number ASC, nc.business_function ASC, yms.subscription ASC
