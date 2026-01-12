{{ config(materialized='view') }}

SELECT *
FROM
  monthly_mgi_most_read_summary;