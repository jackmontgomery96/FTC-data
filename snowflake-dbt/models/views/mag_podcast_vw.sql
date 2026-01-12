{{ config(materialized='view') }}

SELECT
  CONCAT(CAST(YEAR(TO_DATE(traffic_date)) AS VARCHAR), '-', CAST(MONTH(TO_DATE(traffic_date)) AS VARCHAR)) AS year_month,
  pd.episode_name,
  pm.releasedate AS publication_date,
  SUM(omny_downloads) AS downloads,
  SUM(COALESCE(apple_plays, 0)) AS apple_plays,
  SUM(COALESCE(spotify_plays, 0)) AS spotify_plays,
  SUM(COALESCE(mck_plays, 0)) AS mck_plays,
  (SUM(COALESCE(apple_plays, 0)) + SUM(COALESCE(spotify_plays, 0)) + SUM(COALESCE(mck_plays, 0))) AS total_plays
FROM
  podcast_daily_summary_vw pd
LEFT JOIN podcast_metadata_vw pm ON pd.episode_name = pm.episode_name
WHERE (TO_DATE(traffic_date) >= DATEADD(month, -2, DATE_TRUNC('month', CURRENT_DATE())) 
  AND TO_DATE(traffic_date) < DATEADD(month, 0, DATE_TRUNC('month', CURRENT_DATE())) 
  AND omny_downloads IS NOT NULL)
GROUP BY pd.episode_name, YEAR(TO_DATE(traffic_date)), MONTH(TO_DATE(traffic_date)), pm.releasedate;