{{ config(materialized='view') }}

WITH year_month_subscription_company AS (
    SELECT
        year,
        month_number,
        subscription,
        company_name
    FROM emd_monthly_list_mailable_organisation_historical_data
    
    UNION
    
    SELECT
        year,
        month_number,
        subscription,
        company_name
    FROM emd_monthly_list_active_organisation_historical_data
    
    UNION
    
    SELECT
        year,
        month AS month_number,
        subscription_list AS subscription,
        company_name
    FROM emd_monthly_list_subscr_reg_organisation_historical_data
),

base_data AS (
    SELECT
        ymsc.year,
        ymsc.month_number,
        ymsc.subscription,
        nc.business_function AS email_list,
        ymsc.company_name,
        la.active_subscribers,
        la.cl_count,
        lm.monthly_mailable_count,
        ast.active_subscribers AS active_subscriber_total,
        (lr.full_registered_count + lr.subscribed_only_count) AS new_subscribers,
        CASE 
            WHEN ast.active_subscribers > 0 AND la.active_subscribers IS NOT NULL 
            THEN ROUND((la.active_subscribers * 100.0) / ast.active_subscribers, 2)
            ELSE 0 
        END AS percentage_of_list
    FROM year_month_subscription_company ymsc
    LEFT JOIN emd_monthly_list_mailable_organisation_historical_data lm
        ON ymsc.year = lm.year 
        AND ymsc.month_number = lm.month_number 
        AND ymsc.subscription = lm.subscription 
        AND ymsc.company_name = lm.company_name
    LEFT JOIN emd_monthly_list_active_organisation_historical_data la
        ON ymsc.year = la.year 
        AND ymsc.month_number = la.month_number 
        AND ymsc.subscription = la.subscription 
        AND ymsc.company_name = la.company_name
    LEFT JOIN emd_monthly_list_subscr_reg_organisation_historical_data lr
        ON ymsc.year = lr.year 
        AND ymsc.month_number = lr.month 
        AND ymsc.subscription = lr.subscription_list 
        AND ymsc.company_name = lr.company_name
    LEFT JOIN emd_ncodes_mapping_table nc 
        ON ymsc.subscription = nc.ncodes
    LEFT JOIN emd_monthly_list_active_historical_data ast
        ON ymsc.year = ast.year 
        AND ymsc.month_number = ast.month_number 
        AND ymsc.subscription = ast.subscription
    WHERE ymsc.subscription IS NOT NULL 
        AND ymsc.subscription <> '' 
        AND ymsc.company_name IS NOT NULL 
        AND LOWER(ymsc.company_name) <> 'not applicable'
),

ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY year, month_number, subscription ORDER BY active_subscribers DESC) AS rn
    FROM base_data
)

SELECT
    year,
    month_number,
    subscription,
    email_list,
    company_name,
    active_subscribers AS active_subscriber,
    cl_count AS cl_subscriber,
    monthly_mailable_count AS mailable_subscriber,
    active_subscriber_total,
    new_subscribers,
    percentage_of_list
FROM ranked
WHERE rn <= 5000
ORDER BY year ASC, month_number ASC, subscription ASC, company_name ASC
