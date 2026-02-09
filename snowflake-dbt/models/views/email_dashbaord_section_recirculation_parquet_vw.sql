{{ config(materialized='view') }}

recirculation_count
FROM AUDIENCE_INSIGHTS_13867_PROD_DB.AIA_DATALAKE.EMAIL_DASHBOARD_EMAIL_READS_SECTION_PARQUET_VW
WHERE
  previous_page_evar_text IN (SELECT page_evar_name FROM valid_pages)
  AND COALESCE(previous_page_evar_text, '') <> ''
GROUP BY
  dt,
  section,
  newsletter_name
