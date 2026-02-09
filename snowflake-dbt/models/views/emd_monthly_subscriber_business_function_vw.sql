{{ config(materialized='view') }}

WITH year_month_subscription_company AS (
    SELECT
        year,
        month_number,
        subscription,
        business_function_identifier
    FROM emd_monthly_list_mailable_business_function_historical_data
    
    UNION
    
    SELECT
        year,
        month_number,
        subscription,
        business_function_identifier
    FROM emd_monthly_list_active_business_function_historical_data
    
    UNION
    
    SELECT
        year,
        month AS month_number,
        subscription_list AS subscription,
        business_function_identifier
    FROM emd_monthly_list_subscr_reg_business_function_historical_data
),

active_subscriber_totals AS (
    SELECT
        year,
        month_number,
        subscription,
        SUM(active_subscribers) AS total_active_subscribers
    FROM emd_monthly_list_active_business_function_historical_data
    GROUP BY year, month_number, subscription
)

SELECT
    ymsc.year,
    ymsc.month_number,
    ymsc.subscription,
    ymsc.business_function_identifier,
    bf.description AS business_function,
    nc.business_function AS email_list,
    la.active_subscribers AS active_subscriber,
    la.cl_count AS cl_subscriber,
    lm.monthly_mailable_count AS mailable_subscriber,
    ast.total_active_subscribers AS active_subscriber_total,
    (lr.full_registered_count + lr.subscribed_only_count) AS new_subscribers,
    CASE 
        WHEN ast.total_active_subscribers > 0 AND la.active_subscribers IS NOT NULL 
        THEN ROUND((la.active_subscribers * 100.0) / ast.total_active_subscribers, 2)
        ELSE 0 
    END AS percentage_of_list
FROM year_month_subscription_company ymsc
LEFT JOIN emd_monthly_list_mailable_business_function_historical_data lm
    ON ymsc.year = lm.year 
    AND ymsc.month_number = lm.month_number 
    AND ymsc.subscription = lm.subscription 
    AND ymsc.business_function_identifier = lm.business_function_identifier
LEFT JOIN emd_monthly_list_active_business_function_historical_data la
    ON ymsc.year = la.year 
    AND ymsc.month_number = la.month_number 
    AND ymsc.subscription = la.subscription 
    AND ymsc.business_function_identifier = la.business_function_identifier
LEFT JOIN emd_monthly_list_subscr_reg_business_function_historical_data lr
    ON ymsc.year = lr.year 
    AND ymsc.month_number = lr.month 
    AND ymsc.subscription = lr.subscription_list 
    AND ymsc.business_function_identifier = lr.business_function_identifier
LEFT JOIN subscription_business_function_country_mapping bf
    ON ymsc.business_function_identifier = bf.code 
    AND bf.type = 'BusinessFunction'
LEFT JOIN emd_ncodes_mapping_table nc 
    ON ymsc.subscription = nc.ncodes
LEFT JOIN active_subscriber_totals ast
    ON ymsc.year = ast.year 
    AND ymsc.month_number = ast.month_number 
    AND ymsc.subscription = ast.subscription
WHERE ymsc.subscription IS NOT NULL 
    AND ymsc.subscription <> '' 
    AND ymsc.business_function_identifier IS NOT NULL 
    AND ymsc.business_function_identifier <> ''
ORDER BY ymsc.year ASC, ymsc.month_number ASC, ymsc.subscription ASC, ymsc.business_function_identifier ASC
