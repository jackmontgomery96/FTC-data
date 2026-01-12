{{ config(materialized='view') }}

WITH
  powerhouse_Data AS (
   SELECT DISTINCT powerhouse
   FROM
     monthly_article_info
   WHERE ((powerhouse <> '') AND (load_date = CAST(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)) AS VARCHAR)))
) 
SELECT
  CONCAT(CAST(year_y AS VARCHAR), '-', CAST(month_m AS VARCHAR)) year_month
, a.powerhouse
, article_publish_Count
FROM
  (powerhouse_Data a
LEFT JOIN (
   SELECT
     YEAR(CAST(best_guess_publication_date AS DATE)) year_y
   , MONTH(CAST(best_guess_publication_date AS DATE)) month_m
   , powerhouse
   , COUNT(DISTINCT sitecore_id) article_publish_Count
   FROM
     (monthly_article_info a
   INNER JOIN rdl_date_table d ON (d.full_date = CAST(best_guess_publication_date AS DATE)))
   WHERE (((((best_guess_publication_date >= CAST(DATEADD(month, -1, DATE_TRUNC('month', CURRENT_DATE)) AS VARCHAR)) AND (best_guess_publication_date < CAST(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)) AS VARCHAR))) AND (load_date = CAST(DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE)) AS VARCHAR))) AND (NOT (url_text LIKE '%in-the-news%'))) AND (LOWER(content_type) = 'article'))
   GROUP BY YEAR(CAST(best_guess_publication_date AS DATE)), MONTH(CAST(best_guess_publication_date AS DATE)), powerhouse
)  b ON (a.powerhouse = b.powerhouse))
ORDER BY article_publish_Count ASC;