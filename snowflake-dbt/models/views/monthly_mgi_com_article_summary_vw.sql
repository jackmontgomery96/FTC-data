{{ config(materialized='view') }}

SELECT *
FROM
  monthly_mgi_com_article_summary;