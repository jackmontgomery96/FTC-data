{{ config(materialized='view') }}

SELECT *
FROM
  monthly_mgi_abandon_visit_summary
