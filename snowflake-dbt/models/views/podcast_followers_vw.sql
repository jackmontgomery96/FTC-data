{{ config(materialized='view') }}

WITH apple_meta_followers AS (
    SELECT DISTINCT
      podcast_id,
      podcast_name
    FROM {{ ref('apple_podcast_metadata') }}
  ),
  spotify_metadata_ranked AS (
    SELECT *,
      ROW_NUMBER() OVER (PARTITION BY podcast_name, episode_name ORDER BY duration DESC) AS rn
    FROM spotify_podcast_metadata
  ),
  spotify_followers_data AS (
    SELECT DISTINCT
      spm.podcast_name AS podcast_name,
      pfl.followers_count AS followers
    FROM spotify_podcast_followers_lifetime pfl
    INNER JOIN spotify_metadata_ranked spm
      ON pfl.podcast_id = spm.podcast_id
      AND spm.rn = 1
    WHERE pfl.followers_count <> 0
  )
SELECT DISTINCT
  meta.podcast_name,
  af.followers,
  af.un_followers,
  (af.followers - af.un_followers) AS apple_cumulative_followers,
  sf.followers AS spotify_followers,
  af.till_date
FROM apple_followers af
LEFT JOIN apple_meta_followers meta ON af.podcast_id = CAST(meta.podcast_id AS INTEGER)
LEFT JOIN spotify_followers_data sf ON sf.podcast_name = meta.podcast_name
