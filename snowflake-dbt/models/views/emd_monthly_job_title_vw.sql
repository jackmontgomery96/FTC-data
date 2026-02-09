{{ config(materialized='view') }}

WITH year_month_jobtitle_subscription AS (
    SELECT
        year,
        month_number,
        job_title_name,
        subscription
    FROM emd_monthly_list_mailable_job_title_historical_data
    
    UNION
    
    SELECT
        year,
        month_number,
        job_title_name,
        subscription
    FROM emd_monthly_list_active_job_title_historical_data
    
    UNION
    
    SELECT
        year,
        month_number,
        job_title_name,
        subscription
    FROM emd_monthly_list_click_open_rate_job_title_historical_data
    
    UNION
    
    SELECT
        e.year,
        e.month_number,
        e.job_title_name,
        n.ncodes AS subscription
    FROM emd_monthly_list_engaged_job_title_historical_data e
    LEFT JOIN emd_category_ncodes_mapping_table n 
        ON e.category_name = n.category_name
    
    UNION
    
    SELECT
        year,
        month_number,
        job_title_name,
        subscription
    FROM emd_monthly_insights_reads_job_title_vw
    
    UNION
    
    SELECT
        year,
        month AS month_number,
        job_title_name,
        subscription_list AS subscription
    FROM emd_monthly_list_subscr_reg_job_title_historical_data
),

le AS (
    SELECT
        e.year,
        e.month_number,
        e.job_title_name,
        n.ncodes AS subscription,
        e.engaged_subscribers
    FROM emd_monthly_list_engaged_job_title_historical_data e
    LEFT JOIN emd_category_ncodes_mapping_table n 
        ON e.category_name = n.category_name
),

final AS (
    SELECT
        yms.year,
        yms.month_number,
        yms.job_title_name,
        yms.subscription,
        nc.business_function,
        COALESCE(la.active_subscribers, 0) AS active_subscribers,
        COALESCE(la.cl_count, 0) AS cl_count,
        COALESCE(lm.monthly_mailable_count, 0) AS monthly_mailable_count,
        COALESCE(le.engaged_subscribers, 0) AS engaged_subscribers,
        COALESCE(ir.global_reads, 0) AS global_reads,
        COALESCE(ir.insights_reads, 0) AS insights_reads,
        COALESCE(cr.click_rate, 0) AS click_rate,
        COALESCE(cr.open_rate, 0) AS open_rate,
        COALESCE(cr.click_to_open_rate, 0) AS click_to_open_rate,
        COALESCE(ast.active_subscribers, 0) AS total_active_subscribers,
        (COALESCE(lr.full_registered_count, 0) + COALESCE(lr.subscribed_only_count, 0)) AS new_subscribers,
        CASE 
            WHEN COALESCE(ast.active_subscribers, 0) > 0 
            THEN CAST(((la.active_subscribers * 100.0) / NULLIF(ast.active_subscribers, 0)) AS DECIMAL(5, 2))
            ELSE 0 
        END AS percentage_of_list
    FROM year_month_jobtitle_subscription yms
    LEFT JOIN emd_monthly_list_mailable_job_title_historical_data lm
        ON yms.year = lm.year 
        AND yms.month_number = lm.month_number 
        AND yms.job_title_name = lm.job_title_name 
        AND yms.subscription = lm.subscription
    LEFT JOIN emd_monthly_list_active_job_title_historical_data la
        ON yms.year = la.year 
        AND yms.month_number = la.month_number 
        AND yms.job_title_name = la.job_title_name 
        AND yms.subscription = la.subscription
    LEFT JOIN le
        ON yms.year = le.year 
        AND yms.month_number = le.month_number 
        AND yms.job_title_name = le.job_title_name 
        AND yms.subscription = le.subscription
    LEFT JOIN emd_monthly_insights_reads_job_title_vw ir
        ON yms.year = ir.year 
        AND yms.month_number = ir.month_number 
        AND yms.job_title_name = ir.job_title_name 
        AND yms.subscription = ir.subscription
    LEFT JOIN emd_monthly_list_click_open_rate_job_title_historical_data cr
        ON yms.year = cr.year 
        AND yms.month_number = cr.month_number 
        AND yms.job_title_name = cr.job_title_name 
        AND yms.subscription = cr.subscription
    LEFT JOIN emd_monthly_list_subscr_reg_job_title_historical_data lr
        ON yms.year = lr.year 
        AND yms.month_number = lr.month 
        AND yms.job_title_name = lr.job_title_name 
        AND yms.subscription = lr.subscription_list
    LEFT JOIN emd_ncodes_mapping_table nc 
        ON yms.subscription = nc.ncodes
    LEFT JOIN emd_monthly_list_active_historical_data ast
        ON yms.year = ast.year 
        AND yms.month_number = ast.month_number 
        AND yms.subscription = ast.subscription
    WHERE TRIM(COALESCE(nc.business_function, '')) <> ''
)

SELECT
    business_function,
    subscription,
    year,
    month_number,
    job_title_name,
    SUM(active_subscribers) AS active_subscribers,
    SUM(cl_count) AS cl_count,
    SUM(monthly_mailable_count) AS monthly_mailable_count,
    SUM(engaged_subscribers) AS engaged_subscribers,
    SUM(global_reads) AS global_reads,
    SUM(insights_reads) AS insights_reads,
    SUM(new_subscribers) AS new_subscribers,
    ROUND(AVG(click_rate), 2) AS click_rate,
    ROUND(AVG(open_rate), 2) AS open_rate,
    ROUND(AVG(click_to_open_rate), 2) AS click_to_open_rate,
    ROUND(AVG(percentage_of_list), 2) AS percentage_of_list
FROM final
GROUP BY business_function, subscription, year, month_number, job_title_name
ORDER BY year ASC, month_number ASC, business_function ASC, subscription ASC
