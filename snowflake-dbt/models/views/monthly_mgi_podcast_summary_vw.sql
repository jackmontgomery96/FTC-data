{{ config(materialized='view') }}

SELECT *
FROM
  monthly_mgi_podcast_summary
