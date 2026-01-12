{{ config(materialized='view') }}

SELECT
    e.*,
    nc.business_function AS email_list
FROM emd_monthly_list_subscriber_engagement_status_historical_data e
LEFT JOIN emd_ncodes_mapping_table nc 
    ON e.subscription = nc.ncodes;