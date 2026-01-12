{{ config(materialized='view') }}

SELECT *
FROM
  monthly_mgi_share_download_summary;