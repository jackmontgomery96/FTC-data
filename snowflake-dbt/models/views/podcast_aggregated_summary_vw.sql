{{ config(materialized='view') }}

WITH week_month_date AS (
    SELECT
      DATEADD(day, -7, week_begin_date) AS prev_week_begin_date,
      DATEADD(day, -1, week_begin_date) AS prev_week_end_date,
      DATEADD(month, -1, DATE_TRUNC(month, CURRENT_DATE())) AS prev_month_begin_date,
      DATEADD(month, -3, DATE_TRUNC(month, CURRENT_DATE())) AS prev_3_month_begin_date,
      DATEADD(day, -1, DATE_TRUNC(month, CURRENT_DATE())) AS prev_month_end_date,
      full_date
    FROM {{ ref('rdl_date_table') }}
    WHERE full_date = CURRENT_DATE()
  ),

  daily_podcast AS (
    SELECT
      traffic_date,
      episode_name,
      apple_plays,
      apple_unique_listners,
      spotify_unique_listners,
      omny_downloads,
      mck_plays,
      mck_completion,
      web_reads,
      web_download_success,
      web_download_attempt,
      apple_completion,
      spotify_plays,
      spotify_completion
    FROM {{ ref('podcast_daily_summary_vw') }}
  ),

  yearly_podcast AS (
    SELECT
      YEAR(CAST(traffic_date AS DATE)) AS year,
      episode_name,
      traffic_date,
      MAX(traffic_date) AS end_date,
      MIN(traffic_date) AS start_date,
      SUM(apple_plays) AS apple_plays,
      SUM(apple_unique_listners) AS apple_unique_listners,
      SUM(spotify_unique_listners) AS spotify_unique_listners,
      SUM(omny_downloads) AS omny_downloads,
      SUM(mck_plays) AS mck_plays,
      SUM(mck_completion) AS mck_completion,
      SUM(web_reads) AS web_reads,
      SUM(web_download_success) AS web_download_success,
      SUM(web_download_attempt) AS web_download_attempt,
      SUM(apple_completion) AS apple_completion,
      SUM(spotify_plays) AS spotify_plays,
      SUM(spotify_completion) AS spotify_completion
    FROM daily_podcast
    WHERE CAST(traffic_date AS DATE) <= DATEADD(day, -1, DATE_TRUNC(month, CURRENT_DATE()))
    GROUP BY YEAR(CAST(traffic_date AS DATE)), episode_name, traffic_date
  ),

  rdl_dates AS (
    SELECT
      full_date,
      quarter
    FROM rdl_date_table
  ),

  quaterly_podcast AS (
    SELECT
      YEAR(CAST(dp.traffic_date AS DATE)) AS year,
      rd.quarter,
      dp.episode_name,
      dp.traffic_date,
      MIN(dp.traffic_date) AS start_date,
      MAX(dp.traffic_date) AS end_date,
      SUM(dp.apple_plays) AS apple_plays,
      SUM(dp.apple_unique_listners) AS apple_unique_listners,
      SUM(dp.spotify_unique_listners) AS spotify_unique_listners,
      SUM(dp.omny_downloads) AS omny_downloads,
      SUM(dp.mck_plays) AS mck_plays,
      SUM(dp.mck_completion) AS mck_completion,
      SUM(dp.web_reads) AS web_reads,
      SUM(dp.web_download_success) AS web_download_success,
      SUM(dp.web_download_attempt) AS web_download_attempt,
      SUM(dp.apple_completion) AS apple_completion,
      SUM(dp.spotify_plays) AS spotify_plays,
      SUM(dp.spotify_completion) AS spotify_completion
    FROM daily_podcast dp
    LEFT JOIN rdl_dates rd ON CAST(rd.full_date AS VARCHAR) = CAST(dp.traffic_date AS VARCHAR)
    GROUP BY YEAR(CAST(dp.traffic_date AS DATE)), rd.quarter, dp.episode_name, dp.traffic_date
  ),

  monthly_podcast AS (
    SELECT
      dp.episode_name,
      dp.traffic_date,
      MIN(dp.traffic_date) AS start_date,
      MAX(dp.traffic_date) AS end_date,
      SUM(dp.apple_plays) AS apple_plays,
      SUM(dp.apple_unique_listners) AS apple_unique_listners,
      SUM(dp.spotify_unique_listners) AS spotify_unique_listners,
      SUM(dp.omny_downloads) AS omny_downloads,
      SUM(dp.mck_plays) AS mck_plays,
      SUM(dp.mck_completion) AS mck_completion,
      SUM(dp.web_reads) AS web_reads,
      SUM(dp.web_download_success) AS web_download_success,
      SUM(dp.web_download_attempt) AS web_download_attempt,
      SUM(dp.apple_completion) AS apple_completion,
      SUM(dp.spotify_plays) AS spotify_plays,
      SUM(dp.spotify_completion) AS spotify_completion
    FROM daily_podcast dp
    CROSS JOIN week_month_date w
    WHERE CAST(dp.traffic_date AS DATE) >= w.prev_month_begin_date
      AND CAST(dp.traffic_date AS DATE) <= w.prev_month_end_date
    GROUP BY dp.episode_name, dp.traffic_date
  ),

  three_monthly_podcast AS (
    SELECT
      dp.episode_name,
      dp.traffic_date,
      MIN(dp.traffic_date) AS start_date,
      MAX(dp.traffic_date) AS end_date,
      SUM(dp.apple_plays) AS apple_plays,
      SUM(dp.apple_unique_listners) AS apple_unique_listners,
      SUM(dp.spotify_unique_listners) AS spotify_unique_listners,
      SUM(dp.omny_downloads) AS omny_downloads,
      SUM(dp.mck_plays) AS mck_plays,
      SUM(dp.mck_completion) AS mck_completion,
      SUM(dp.web_reads) AS web_reads,
      SUM(dp.web_download_success) AS web_download_success,
      SUM(dp.web_download_attempt) AS web_download_attempt,
      SUM(dp.apple_completion) AS apple_completion,
      SUM(dp.spotify_plays) AS spotify_plays,
      SUM(dp.spotify_completion) AS spotify_completion
    FROM daily_podcast dp
    CROSS JOIN week_month_date w
    WHERE CAST(dp.traffic_date AS DATE) >= w.prev_3_month_begin_date
      AND CAST(dp.traffic_date AS DATE) <= w.prev_month_end_date
    GROUP BY dp.episode_name, dp.traffic_date
  ),

  weekly_podcast AS (
    SELECT
      dp.episode_name,
      dp.traffic_date,
      MIN(dp.traffic_date) AS start_date,
      MAX(dp.traffic_date) AS end_date,
      SUM(dp.apple_plays) AS apple_plays,
      SUM(dp.apple_unique_listners) AS apple_unique_listners,
      SUM(dp.spotify_unique_listners) AS spotify_unique_listners,
      SUM(dp.omny_downloads) AS omny_downloads,
      SUM(dp.mck_plays) AS mck_plays,
      SUM(dp.mck_completion) AS mck_completion,
      SUM(dp.web_reads) AS web_reads,
      SUM(dp.web_download_success) AS web_download_success,
      SUM(dp.web_download_attempt) AS web_download_attempt,
      SUM(dp.apple_completion) AS apple_completion,
      SUM(dp.spotify_plays) AS spotify_plays,
      SUM(dp.spotify_completion) AS spotify_completion
    FROM daily_podcast dp
    CROSS JOIN week_month_date w
    WHERE CAST(dp.traffic_date AS DATE) >= w.prev_week_begin_date
      AND CAST(dp.traffic_date AS DATE) <= w.prev_week_end_date
    GROUP BY dp.episode_name, dp.traffic_date
  ),

  time_period_podcast AS (
    SELECT 1 AS time_period_number, start_date, end_date, traffic_date, episode_name,
      apple_plays, apple_unique_listners, spotify_unique_listners, omny_downloads,
      mck_plays, mck_completion, web_reads, web_download_success, web_download_attempt,
      apple_completion, spotify_plays, spotify_completion
    FROM monthly_podcast
    UNION ALL
    SELECT 2, start_date, end_date, traffic_date, episode_name,
      apple_plays, apple_unique_listners, spotify_unique_listners, omny_downloads,
      mck_plays, mck_completion, web_reads, web_download_success, web_download_attempt,
      apple_completion, spotify_plays, spotify_completion
    FROM three_monthly_podcast
    UNION ALL
    SELECT 3, start_date, end_date, traffic_date, episode_name,
      apple_plays, apple_unique_listners, spotify_unique_listners, omny_downloads,
      mck_plays, mck_completion, web_reads, web_download_success, web_download_attempt,
      apple_completion, spotify_plays, spotify_completion
    FROM weekly_podcast
    UNION ALL
    SELECT year, start_date, end_date, traffic_date, episode_name,
      apple_plays, apple_unique_listners, spotify_unique_listners, omny_downloads,
      mck_plays, mck_completion, web_reads, web_download_success, web_download_attempt,
      apple_completion, spotify_plays, spotify_completion
    FROM yearly_podcast
    UNION ALL
    SELECT quarter, start_date, end_date, traffic_date, episode_name,
      apple_plays, apple_unique_listners, spotify_unique_listners, omny_downloads,
      mck_plays, mck_completion, web_reads, web_download_success, web_download_attempt,
      apple_completion, spotify_plays, spotify_completion
    FROM quaterly_podcast
    ORDER BY time_period_number DESC, episode_name ASC
  )

SELECT DISTINCT
  ps.time_period_number,
  ps.start_date,
  ps.end_date,
  ps.traffic_date,
  pm.podcast_name,
  ps.episode_name,
  pm.releasedate AS published_date,
  pm.duration AS podcast_duration,
  COALESCE(NULLIF(pm.standard_practice_name, ''), '-') AS standard_practice_name,
  COALESCE(NULLIF(pm.by_author_text, ''), '-') AS by_author_text,
  pm.powerhouse,
  ps.apple_plays,
  ps.apple_unique_listners,
  ps.spotify_unique_listners,
  ps.omny_downloads,
  ps.mck_plays,
  ps.mck_completion,
  ps.web_reads,
  ps.web_download_success,
  ps.web_download_attempt,
  ps.apple_completion,
  ps.spotify_plays,
  ps.spotify_completion
FROM time_period_podcast ps
LEFT JOIN podcast_metadata_vw pm
  ON LOWER(ps.episode_name) = LOWER(pm.episode_name)
