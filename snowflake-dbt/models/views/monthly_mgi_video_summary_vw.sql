{{ config(materialized='view') }}

SELECT *
FROM
  monthly_mgi_video_summary
