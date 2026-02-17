{{ config(materialized='view') }}

WITH PODCAST_DOWNLOAD_SOURCE AS (
    SELECT
        o.download_date AS traffic_date,
        o.clip_title AS episode_name,
        o.user_agent_family AS source,
        SUM(download_count) AS download_count
    FROM
        OMNY_DAILY_SUMMARY_DATA AS o
    WHERE
        download_date >= '2023-01-01'
    GROUP BY
        o.download_date, o.clip_title, o.user_agent_family
),
PERIOD_NUMBER_SRC AS (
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
            source,
            download_count
        FROM
            PODCAST_DOWNLOAD_SOURCE
    ),
    yearly_podcast AS (
        SELECT
            YEAR(CAST(traffic_date AS DATE)) AS year,
            traffic_date,
            MIN(traffic_date) AS start_date,
            MAX(traffic_date) AS end_date,
            episode_name,
            source,
            SUM(download_count) AS download_count
        FROM
            daily_podcast
        WHERE
            CAST(traffic_date AS DATE) <= DATEADD('day', -1, DATE_TRUNC('month', CURRENT_DATE()))
        GROUP BY
            YEAR(CAST(traffic_date AS DATE)), episode_name, traffic_date, source
    ),
    quaterly_podcast AS (
        SELECT
            YEAR(CAST(traffic_date AS DATE)) AS year,
            quarter,
            episode_name,
            traffic_date,
            MIN(traffic_date) AS start_date,
            MAX(traffic_date) AS end_date,
            source,
            SUM(download_count) AS download_count
        FROM
            daily_podcast
        LEFT JOIN
            RDL_DATE_TABLE ON CAST(full_date AS VARCHAR) = CAST(traffic_date AS VARCHAR)
        GROUP BY
            YEAR(CAST(traffic_date AS DATE)), quarter, episode_name, traffic_date, source
    ),
    monthly_podcast AS (
        SELECT
            episode_name,
            traffic_date,
            MIN(traffic_date) AS start_date,
            MAX(traffic_date) AS end_date,
            source,
            SUM(download_count) AS download_count
        FROM
            daily_podcast
        CROSS JOIN
            week_month_date
        WHERE
            CAST(traffic_date AS DATE) >= prev_month_begin_date
            AND CAST(traffic_date AS DATE) <= prev_month_end_date
        GROUP BY
            episode_name, traffic_date, source
    ),
    three_monthly_podcast AS (
        SELECT
            episode_name,
            traffic_date,
            MIN(traffic_date) AS start_date,
            MAX(traffic_date) AS end_date,
            source,
            SUM(download_count) AS download_count
        FROM
            daily_podcast
        CROSS JOIN
            week_month_date
        WHERE
            CAST(traffic_date AS DATE) >= prev_3_month_begin_date
            AND CAST(traffic_date AS DATE) <= prev_month_end_date
        GROUP BY
            episode_name, traffic_date, source
    ),
    weekly_podcast AS (
        SELECT
            episode_name,
            traffic_date,
            MIN(traffic_date) AS start_date,
            MAX(traffic_date) AS end_date,
            source,
            SUM(download_count) AS download_count
        FROM
            daily_podcast
        CROSS JOIN
            week_month_date
        WHERE
            CAST(traffic_date AS DATE) >= prev_week_begin_date
            AND CAST(traffic_date AS DATE) <= prev_week_end_date
        GROUP BY
            episode_name, traffic_date, source
    )
    SELECT 1 AS time_period_number, episode_name, traffic_date, start_date, end_date, source, download_count FROM monthly_podcast
    UNION ALL
    SELECT 2 AS time_period_number, episode_name, traffic_date, start_date, end_date, source, download_count FROM three_monthly_podcast
    UNION ALL
    SELECT 3 AS time_period_number, episode_name, traffic_date, start_date, end_date, source, download_count FROM weekly_podcast
    UNION ALL
    SELECT year AS time_period_number, episode_name, traffic_date, start_date, end_date, source, download_count FROM yearly_podcast
    UNION ALL
    SELECT quarter AS time_period_number, episode_name, traffic_date, start_date, end_date, source, download_count FROM quaterly_podcast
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
    p.source,
    p.download_count
FROM
    PERIOD_NUMBER_SRC AS p
LEFT JOIN
    PODCAST_METADATA_VW AS pm ON LOWER(p.episode_name) = LOWER(pm.episode_name)
ORDER BY
    time_period_number DESC,
    episode_name ASC
