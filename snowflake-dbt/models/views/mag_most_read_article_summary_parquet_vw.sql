{{ config(materialized='view') }}

SELECT
  'web' AS source,
  year_month,
  sitecore_id,
  total_visitor_count,
  total_page_view,
  visitor_level_scroll_visitor_count,
  visitor_level_total_time_spent,
  hit_level_scroll_visitor_count
FROM
  mag_popular_article_summary_parquet_vw
UNION SELECT
  ap.source,
  CONCAT(CAST(ap.year_y AS STRING), '-', CAST(ap.month_m AS STRING)) AS year_month,
  ap.sitecore_prop_id AS sitecore_id,
  ap.total_visitor_count,
  ap.total_page_view,
  0 AS visitor_level_scroll_visitor_count,
  0 AS visitor_level_total_time_spent,
  0 AS hit_level_scroll_visitor_count
FROM
  (
   SELECT
     'app' AS source,
     a.year_y,
     a.month_m,
     a.sitecore_prop_id,
     COUNT(DISTINCT a.visitor_id) AS total_visitor_count,
     SUM(page_view) AS total_page_view
   FROM
     (
      SELECT
        YEAR(TO_DATE(traffic_date)) AS year_y,
        MONTH(TO_DATE(traffic_date)) AS month_m,
        sitecore_prop_id,
        visitor_id,
        page_view
      FROM
        monthly_app_summary_parquet a
      WHERE ((LOWER(page_name) LIKE 'article%' OR sitecore_prop_id IN (SELECT DISTINCT sitecore_id
FROM
  article_info
WHERE LOWER(content_type) IN ('article', 'article - about us')
)) AND TO_DATE(traffic_date) >= DATEADD(month, -2, DATE_TRUNC('month', CURRENT_DATE())) AND TO_DATE(traffic_date) < DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE())))
   ) a
   GROUP BY 'app', a.year_y, a.month_m, a.sitecore_prop_id
) ap
