{{ config(materialized='view') }}

SELECT
  CONCAT(CAST(YEAR(TO_DATE(dt)) AS VARCHAR), '-', CAST(MONTH(TO_DATE(dt)) AS VARCHAR)) AS year_month,
  sitecore_evar_id,
  TRIM(REGEXP_REPLACE(post_evar141, '^[0-9.]+', '')) AS episode_name,
  best_guess_publication_date,
  SUM(CASE WHEN on_site_audio_play_event_indicator = 1 THEN 1 ELSE 0 END) AS audio_play,
  SUM(CASE WHEN on_site_audio_75percent_event_indicator = 1 THEN 1 ELSE 0 END) AS audio_75_percent
FROM
  (web_hit_data w
INNER JOIN rdl_date_table d ON (CAST(w.dt AS DATE) = d.full_date))
INNER JOIN article_info m ON (m.sitecore_id = w.sitecore_evar_id)
WHERE (dt >= '2023-10-01' AND exclude_hit = 0 AND NOT (hit_source IN (5, 7, 8, 9)) AND post_evar141 <> '' AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org') AND site_section_5_evar_name <> 'dGhlLXNlbW')
GROUP BY YEAR(TO_DATE(dt)), MONTH(TO_DATE(dt)), sitecore_evar_id, post_evar141, best_guess_publication_date
ORDER BY year_month ASC, audio_play DESC
