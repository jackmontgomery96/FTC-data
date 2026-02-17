{{ config(materialized='view') }}

WITH omny_meta AS (
    SELECT
      program_name,
      TRIM(clip_title) AS clip_title
    FROM
      {{ ref('omny_daily_summary_data') }}
  ),

  apple_meta AS (
    SELECT
      podcast_name,
      episode_name,
      releasedate,
      duration
    FROM (
      SELECT
        podcast_name,
        episode_name,
        releasedate,
        duration,
        ROW_NUMBER() OVER (PARTITION BY episode_name ORDER BY duration DESC) AS rn
      FROM
        APPLE_PODCAST_METADATA where DURATION is not null
    )
    WHERE rn = 1
  ),

  site_core_meta AS (
    SELECT
      sitecore_id,
      title_text,
      standard_practice_name,
      by_author_text,
      powerhouse
    FROM
      ARTICLE_INFO
    WHERE 
      (article_type = 'Podcast')
  ),

  metadata_final AS (
    SELECT DISTINCT
      o.program_name AS podcast_name,
      o.clip_title AS episode_name,
      s.sitecore_id,
      a.releasedate,
      a.duration,
      s.standard_practice_name,
      s.by_author_text,
      s.powerhouse,
      ROW_NUMBER() OVER (PARTITION BY o.clip_title ORDER BY a.duration DESC) AS rn1
    FROM
      omny_meta AS o
    LEFT JOIN 
      apple_meta AS a ON LOWER(o.clip_title) = LOWER(a.episode_name)
    LEFT JOIN 
      site_core_meta AS s ON LOWER(o.clip_title) = LOWER(s.title_text)
  )

SELECT DISTINCT
  podcast_name,
  episode_name,
  releasedate,
  duration,
  standard_practice_name,
  by_author_text,
  powerhouse
FROM
  metadata_final
WHERE
  rn1 = 1
