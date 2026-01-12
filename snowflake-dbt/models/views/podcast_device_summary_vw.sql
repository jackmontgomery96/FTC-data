{{ config(materialized='view') }}

(
    WITH
    web_data AS (
        SELECT
            dt,
            title_Text AS episode_name,
            (CASE WHEN device_type = 'Mobile Phone' THEN 'Mobile' ELSE device_type END) AS device_type,
            SUM(CASE WHEN on_site_audio_play_event_indicator = 1 THEN 1 ELSE 0 END) AS audio_play,
            SUM(CASE WHEN on_site_audio_75percent_event_indicator = 1 THEN 1 ELSE 0 END) AS audio_75_complete
        FROM
            WEB_HIT_DATA AS w
        INNER JOIN
            ARTICLE_INFO AS a ON (w.sitecore_evar_id = a.sitecore_id)
        WHERE
            dt >= '2023-01-01'
            AND exclude_hit = 0
            AND NOT (hit_source IN (5, 7, 8, 9))
            AND sitecore_Evar_id <> ''
            AND title_Text <> ''
        GROUP BY
            dt, sitecore_evar_id, title_Text, device_type
    ),
    omny_data AS (
        SELECT
            download_Date,
            TRIM(clip_title) AS clip_title,
            device_type,
            SUM(download_count) AS download_count
        FROM
            OMNY_DAILY_SUMMARY_DATA
        WHERE
            download_date >= '2023-01-01'
        GROUP BY
            download_date, program_name, clip_title, device_type
    )
    SELECT
        o.download_date AS traffic_date,
        o.clip_title AS episode_name,
        o.device_type,
        o.download_count,
        w.audio_play
    FROM
        omny_data AS o
    LEFT JOIN
        web_data AS w ON LOWER(w.episode_name) = LOWER(o.clip_title)
                      AND w.device_type = o.device_type
                      AND w.dt = o.download_date
),
PERIOD_NUMBER_PODCAST AS (
    WITH
    week_month_date AS (
        SELECT
            DATEADD('day', -7, week_begin_date) AS prev_week_begin_date,
            DATEADD('day', -1, week_begin_date) AS prev_week_end_date,
            DATEADD('month', -1, DATE_TRUNC('month', CURRENT_DATE())) AS prev_month_begin_date,
            DATEADD('month', -3, DATE_TRUNC('month', CURRENT_DATE())) AS prev_3_month_begin_date,
            DATEADD('day', -1, DATE_TRUNC('month', CURRENT_DATE())) AS prev_month_end_date,
            full_date
        FROM
            RDL_DATE_TABLE
        WHERE
            full_date = CURRENT_DATE()
    ),
    daily_podcast AS (
        SELECT
            traffic_date,
            episode_name,
            device_type,
            download_count,
            audio_play
        FROM
            PODCAST_DEVICE
    ),
    yearly_podcast AS (
        SELECT
            YEAR(CAST(traffic_date AS DATE)) AS year,
            traffic_date,
            MIN(traffic_date) AS start_date,
            MAX(traffic_date) AS end_date,
            episode_name,
            device_type,
            SUM(download_count) AS download_count,
            SUM(audio_play) AS audio_play
        FROM
            daily_podcast
        WHERE
            CAST(traffic_date AS DATE) <= DATEADD('day', -1, DATE_TRUNC('month', CURRENT_DATE()))
        GROUP BY
            YEAR(CAST(traffic_date AS DATE)), episode_name, traffic_date, device_type
    ),
    quaterly_podcast AS (
        SELECT
            YEAR(CAST(traffic_date AS DATE)) AS year,
            quarter,
            episode_name,
            traffic_date,
            MIN(traffic_date) AS start_date,
            MAX(traffic_date) AS end_date,
            device_type,
            SUM(download_count) AS download_count,
            SUM(audio_play) AS audio_play
        FROM
            daily_podcast
        LEFT JOIN
            RDL_DATE_TABLE ON CAST(full_date AS VARCHAR) = CAST(traffic_date AS VARCHAR)
        GROUP BY
            YEAR(CAST(traffic_date AS DATE)), quarter, episode_name, traffic_date, device_type
    ),
    monthly_podcast AS (
        SELECT
            episode_name,
            traffic_date,
            MIN(traffic_date) AS start_date,
            MAX(traffic_date) AS end_date,
            device_type,
            SUM(download_count) AS download_count,
            SUM(audio_play) AS audio_play
        FROM
            daily_podcast
        CROSS JOIN -- Use CROSS JOIN as there is no join condition specified in the original query
            week_month_date
        WHERE
            CAST(traffic_date AS DATE) >= prev_month_begin_date
            AND CAST(traffic_date AS DATE) <= prev_month_end_date
        GROUP BY
            episode_name, traffic_date, device_type
    ),
    three_monthly_podcast AS (
        SELECT
            episode_name,
            traffic_date,
            MIN(traffic_date) AS start_date,
            MAX(traffic_date) AS end_date,
            device_type,
            SUM(download_count) AS download_count,
            SUM(audio_play) AS audio_play
        FROM
            daily_podcast
        CROSS JOIN
            week_month_date
        WHERE
            CAST(traffic_date AS DATE) >= prev_3_month_begin_date
            AND CAST(traffic_date AS DATE) <= prev_month_end_date
        GROUP BY
            episode_name, traffic_date, device_type
    ),
    weekly_podcast AS (
        SELECT
            episode_name,
            traffic_date,
            MIN(traffic_date) AS start_date,
            MAX(traffic_date) AS end_date,
            device_type,
            SUM(download_count) AS download_count,
            SUM(audio_play) AS audio_play
        FROM
            daily_podcast
        CROSS JOIN
            week_month_date
        WHERE
            CAST(traffic_date AS DATE) >= prev_week_begin_date
            AND CAST(traffic_date AS DATE) <= prev_week_end_date
        GROUP BY
            episode_name, traffic_date, device_type
    )
    SELECT 1 AS time_period_number, episode_name, traffic_date, start_date, end_date, device_type, download_count, audio_play FROM monthly_podcast
    UNION ALL
    SELECT 2 AS time_period_number, episode_name, traffic_date, start_date, end_date, device_type, download_count, audio_play FROM three_monthly_podcast
    UNION ALL
    SELECT 3 AS time_period_number, episode_name, traffic_date, start_date, end_date, device_type, download_count, audio_play FROM weekly_podcast
    UNION ALL
    SELECT year AS time_period_number, episode_name, traffic_date, start_date, end_date, device_type, download_count, audio_play FROM yearly_podcast
    UNION ALL
    SELECT quarter AS time_period_number, episode_name, traffic_date, start_date, end_date, device_type, download_count, audio_play FROM quaterly_podcast
)
SELECT
    p.time_period_number,
    p.episode_name,
    p.traffic_date,
    p.start_date,
    p.end_date,
    pm.podcast_name,
    pm.releasedate AS published_date,
    pm.duration AS podcast_duration,
    COALESCE(NULLIF(pm.standard_practice_name, ''), '-') AS standard_practice_name,
    COALESCE(NULLIF(pm.by_author_text, ''), '-') AS by_author_text,
    pm.powerhouse,
    p.device_type,
    p.download_count,
    p.audio_play
FROM
    period_number_podcast AS p
LEFT JOIN
    PODCAST_METADATA_VW AS pm ON LOWER(p.episode_name) = LOWER(pm.episode_name)
-- The ORDER BY clause is moved to the final SELECT statement
ORDER BY
    time_period_number DESC,
    episode_name ASC;