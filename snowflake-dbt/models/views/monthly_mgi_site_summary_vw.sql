{{ config(materialized='view') }}

SELECT *
FROM
  monthly_mgi_site_summary;