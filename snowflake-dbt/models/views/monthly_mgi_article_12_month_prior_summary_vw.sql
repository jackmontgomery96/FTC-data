{{ config(materialized='view') }}

SELECT *
FROM
  monthly_mgi_article_12_month_prior_summary
