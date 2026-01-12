{{ config(materialized='view') }}

WITH year_month_country_subscription AS (
    SELECT
        year,
        month_number,
        COALESCE(NULLIF(TRIM(country_name), ''), 'NA') AS country_name,
        subscription
    FROM emd_monthly_list_mailable_location_historical_data
    
    UNION
    
    SELECT
        year,
        month_number,
        COALESCE(NULLIF(TRIM(country_name), ''), 'NA') AS country_name,
        subscription
    FROM emd_monthly_list_active_location_historical_data
    
    UNION
    
    SELECT
        year,
        month AS month_number,
        COALESCE(NULLIF(TRIM(country_name), ''), 'NA') AS country_name,
        subscription_list AS subscription
    FROM emd_monthly_list_subscr_reg_location_historical_data
)

SELECT
    ymc.year,
    ymc.month_number,
    ymc.country_name,
    ymc.subscription,
    nc.business_function AS email_list,
    lm.monthly_mailable_count,
    la.active_subscribers,
    la.cl_count,
    (ls.full_registered_count + ls.subscribed_only_count) AS new_subscribers,
    ast.active_subscribers AS active_subscriber_total,
    CASE 
        WHEN ast.active_subscribers > 0 AND la.active_subscribers IS NOT NULL 
        THEN ROUND((la.active_subscribers * 100.0) / ast.active_subscribers, 2)
        ELSE 0 
    END AS percentage_of_list
FROM year_month_country_subscription ymc
LEFT JOIN emd_monthly_list_mailable_location_historical_data lm
    ON ymc.year = lm.year 
    AND ymc.month_number = lm.month_number 
    AND ymc.subscription = lm.subscription 
    AND ymc.country_name = COALESCE(NULLIF(TRIM(lm.country_name), ''), 'NA')
LEFT JOIN emd_monthly_list_active_location_historical_data la
    ON ymc.year = la.year 
    AND ymc.month_number = la.month_number 
    AND ymc.subscription = la.subscription 
    AND ymc.country_name = COALESCE(NULLIF(TRIM(la.country_name), ''), 'NA')
LEFT JOIN emd_monthly_list_subscr_reg_location_historical_data ls
    ON ymc.year = ls.year 
    AND ymc.month_number = ls.month 
    AND ymc.subscription = ls.subscription_list 
    AND ymc.country_name = COALESCE(NULLIF(TRIM(ls.country_name), ''), 'NA')
LEFT JOIN emd_ncodes_mapping_table nc 
    ON ymc.subscription = nc.ncodes
LEFT JOIN emd_monthly_list_active_historical_data ast
    ON ymc.year = ast.year 
    AND ymc.month_number = ast.month_number 
    AND ymc.subscription = ast.subscription
WHERE ymc.country_name IS NOT NULL 
    AND ymc.subscription IS NOT NULL
ORDER BY ymc.year ASC, ymc.month_number ASC, ymc.country_name ASC, ymc.subscription ASC;