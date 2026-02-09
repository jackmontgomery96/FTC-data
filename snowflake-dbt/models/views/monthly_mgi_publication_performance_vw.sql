{{ config(materialized='view') }}

SELECT *
FROM
  monthly_mgi_publication_performance_summary
