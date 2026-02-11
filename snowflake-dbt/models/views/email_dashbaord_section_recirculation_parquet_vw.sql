{{ config(materialized='view') }}

WITH valid_pages AS (
  SELECT DISTINCT page_evar_name
  FROM article_info
  WHERE page_evar_name IS NOT NULL
)
SELECT
  dt,
  section,
  newsletter_name,
  COUNT(*) AS recirculation_count
FROM AUDIENCE_INSIGHTS_13867_UAT_DB.AIA_DATALAKE.EMAIL_DASHBOARD_EMAIL_READS_SECTION_PARQUET_VW
WHERE
  previous_page_evar_text IN (SELECT page_evar_name FROM valid_pages)
  AND COALESCE(previous_page_evar_text, '') <> ''
GROUP BY
  dt,
  section,
  newsletter_name
