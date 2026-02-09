{{ config(materialized='view') }}

SELECT *
FROM
  monthly_mgi_referral_summary
