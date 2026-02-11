{{ config(materialized='view') }}

SELECT
  email_list,
FROM emd_monthly_list_email_retention_historical_data AS e
LEFT JOIN emd_ncodes_mapping_table AS nc
    ON e.subscription_list = nc.ncodes
