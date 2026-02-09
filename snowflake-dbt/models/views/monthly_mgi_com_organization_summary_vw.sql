{{ config(materialized='view') }}

SELECT *
FROM
  monthly_mgi_com_organization_summary
