{{ config(materialized='view') }}

WITH podcast_summary AS (
  SELECT
    episode_name,
    SUM(apple_plays) AS apple_plays,
    SUM(spotify_plays) AS spotify_plays,
    SUM(mck_plays) AS mck_plays,
    SUM(omny_downloads) AS omny_downloads,
    SUM(web_reads) AS web_reads,
    SUM(web_download_success) AS web_download_success,
    SUM(mck_completion) AS mck_completion
  FROM podcast_daily_summary_vw
  GROUP BY episode_name
)
SELECT DISTINCT
  pm.podcast_name AS podcast_name,
  ps.episode_name AS episode_name,
  COALESCE(NULLIF(pm.standard_practice_name, ''), '-') AS standard_practice_name,
  COALESCE(NULLIF(pm.by_author_text, ''), '-') AS by_author_text,
  pm.powerhouse,
  apple_plays,
  spotify_plays,
  omny_downloads,
  mck_plays,
  mck_completion,
  web_reads,
  web_download_success,
  pf.apple_cumulative_followers,
  pf.spotify_followers
FROM all_time_sum ps
LEFT JOIN podcast_metadata_vw pm
  ON LOWER(ps.episode_name) = LOWER(pm.episode_name)
LEFT JOIN podcast_followers_vw pf
  ON pm.podcast_name = pf.podcast_name
