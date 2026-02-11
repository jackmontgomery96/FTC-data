{{ config(materialized='view') }}

WITH omny_data AS (
    SELECT
      download_date,
      TRIM(clip_title) AS clip_title,
      SUM(download_count) AS download_count
    FROM omny_daily_summary_data
    WHERE download_date >= '2023-01-01'
    GROUP BY download_date, clip_title
  ),
  apple_metadata_ranked AS (
    SELECT *,
      ROW_NUMBER() OVER (PARTITION BY podcast_name, episode_name ORDER BY duration DESC) AS rn
    FROM apple_podcast_metadata
    where duration is not null
  ),
  apple_data AS (
    SELECT
      b.episode_name,
      a.date AS dt,
      SUM(a.daily_plays_count) AS daily_plays_count,
      SUM(a.daily_uniquelistenerscount) AS daily_uniquelistenerscount,
      SUM(a.totaltimelistened) AS apple_completion
    FROM apple_podcast_daily_summary_data a
    LEFT JOIN apple_metadata_ranked b
      ON a.episode = b.episode_id AND b.rn = 1
    WHERE a.date >= '2023-01-01'
    GROUP BY b.episode_name, a.date
  ),
  web_data AS (
    SELECT
      w.dt,
      a.title_text AS episode_name,
      SUM(CASE WHEN w.on_site_audio_play_event_indicator = 1 THEN 1 ELSE 0 END) AS audio_play,
      SUM(CASE WHEN w.on_site_audio_75percent_event_indicator = 1 THEN 1 ELSE 0 END) AS audio_75_complete,
      SUM(CASE WHEN w.post_page_event = 0 THEN 1 ELSE 0 END) AS web_reads,
      SUM(w.event71_event_indicator) AS web_download_success_count,
      SUM(w.download_event_indicator) AS web_download_attempt_count
    FROM web_hit_data w
    INNER JOIN article_info a
      ON w.sitecore_evar_id = a.sitecore_id
    WHERE w.exclude_hit = 0
      AND w.hit_source NOT IN (5, 7, 8, 9)
      AND w.sitecore_evar_id <> ''
      AND a.title_text <> ''
      AND w.dt >= '2023-01-01'
      AND LOWER(TRIM(w.site_section_2_evar_name)) <> 'alumni'
      AND LOWER(w.user_server) IN (
        'www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de',
        'covid-tracker.mckinsey.com', 'www.mckinsey.org'
      )
      AND (
        w.post_evar88 NOT IN (
          'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp',
          'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
          'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
          'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
        ) OR w.post_evar88 IS NULL
      )
      AND (
        (LOWER(a.content_type) IN ('article', 'podcast', 'podcast-office') AND LOWER(a.article_type) = 'podcast')
        OR LOWER(a.article_type) = 'podcast'
      )
    GROUP BY w.dt, a.title_text
  ),
  spotify_metadata_ranked AS (
    SELECT *,
      ROW_NUMBER() OVER (PARTITION BY podcast_name, episode_name ORDER BY duration DESC) AS rn
    FROM spotify_podcast_metadata
  ),
  spotify_data AS (
    SELECT
      b.episode_name,
      a.date AS dt,
      SUM(a.daily_total_plays_0_or_more_s) AS daily_plays_count,
      SUM(a.daily_unique_listeners) AS daily_uniquelistenerscount,
      SUM(a.average_completion_seconds) AS spotify_completion
    FROM spotify_episode_daily_summary a
    LEFT JOIN spotify_metadata_ranked b
      ON a.episode_id = b.episode_id AND b.rn = 1
    WHERE a.date >= '2023-01-01'
    GROUP BY b.episode_name, a.date
  ),
  agg_podcast_data AS (
    SELECT
      COALESCE(spotify.dt, omny.download_date, web.dt, apple.dt) AS traffic_date,
      COALESCE(omny.clip_title, web.episode_name, apple.episode_name, spotify.episode_name) AS episode_name,
      apple.daily_plays_count AS apple_plays,
      apple.daily_uniquelistenerscount AS apple_unique_listners,
      spotify.daily_uniquelistenerscount AS spotify_unique_listners,
      omny.download_count AS omny_downloads,
      web.audio_play AS mck_plays,
      web.audio_75_complete AS mck_completion,
      web.web_reads,
      web.web_download_success_count AS web_download_success,
      web.web_download_attempt_count AS web_download_attempt,
      apple.apple_completion,
      spotify.daily_plays_count AS spotify_plays,
      spotify.spotify_completion
    FROM omny_data omny
    FULL OUTER JOIN apple_data apple
      ON LOWER(omny.clip_title) = LOWER(apple.episode_name) AND omny.download_date = apple.dt
    FULL OUTER JOIN web_data web
      ON LOWER(omny.clip_title) = LOWER(web.episode_name) AND omny.download_date = web.dt
    FULL OUTER JOIN spotify_data spotify
      ON LOWER(omny.clip_title) = LOWER(spotify.episode_name) AND omny.download_date = spotify.dt
  )
SELECT DISTINCT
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
FROM agg_podcast_data p
WHERE p.episode_name IN (SELECT clip_title FROM omny_data)
