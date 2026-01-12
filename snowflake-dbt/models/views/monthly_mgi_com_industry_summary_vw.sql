{{ config(materialized='view') }}

SELECT *
FROM
  monthly_mgi_com_industry_summary;