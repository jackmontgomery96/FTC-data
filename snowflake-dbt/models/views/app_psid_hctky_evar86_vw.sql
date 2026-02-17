{{ config(materialized='view') }}

WITH all_distinct_visitor_id AS (
    SELECT DISTINCT visitor_id
    FROM {{ ref('app_hit_data') }} a
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
),

ps_prop_id AS (
    SELECT DISTINCT
        a.visitor_id,
        CAST(a.ps_prop_id AS VARCHAR) AS user_identifier
    FROM {{ ref('app_hit_data') }} a
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
),

all_distinct_visitor_id AS (
    SELECT DISTINCT visitor_id
    FROM {{ ref('app_hit_data') }} a
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
),

hctky AS (
    SELECT DISTINCT
        a.visitor_id,
        CASE
            WHEN ps_prop_id = 0
             AND LENGTH(SPLIT_PART(SPLIT_PART(post_evar48, '&hctky=', 2), '&', 1)) <= 8
            THEN CAST(SPLIT_PART(SPLIT_PART(post_evar48, '&hctky=', 2), '&', 1) AS VARCHAR)
            ELSE ''
        END AS USER_ID_hctky
    FROM {{ ref('app_hit_data') }} a
    WHERE ps_prop_id = 0
      AND CAST(SPLIT_PART(SPLIT_PART(post_evar48, '&hctky=', 2), '&', 1) AS VARCHAR) <> ''
      AND exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
),

cl4p_cl4c AS (
    SELECT DISTINCT
        w.visitor_id,
        REPLACE(w.post_evar87, 'cl4p-', '') AS post_evar87
    FROM {{ ref('app_hit_data') }} w
    INNER JOIN organization_contact c
        ON REPLACE(w.post_evar87, 'cl4p-', '') = c.contact_identifier
    INNER JOIN organization_account a
        ON c.organization_identifier = a.organization_identifier
    WHERE w.post_evar87 IS NOT NULL
      AND w.post_evar87 <> ''
      AND a.organization_identifier NOT IN (
            '0018X00003EQ3uvQAD',
            '001o000000DiLKWAA3',
            '001o000000xG6WUAA0'
        )
      AND c.contact_record_type_name = 'Public Contact'
      AND c.delete_indicator_text = 'false'
      AND a.delete_indicator_text = false
      AND LOWER(c.email_address_text) NOT LIKE '%mckinsey.com%'
      AND c.email_address_text IS NOT NULL
      AND c.email_address_text <> ''
      AND w.exclude_hit = 0
      AND w.hit_source NOT IN (5, 7, 8, 9)
),

final_output_2 AS (
    SELECT
        all_vis.visitor_id,
        c1.user_identifier AS USER_ID,
        c2.USER_ID_hctky,
        c4.post_evar87 AS cl4p_cl4c,
        COALESCE(
            NULLIF(TRIM( c4.post_evar87), ''),
            NULLIF(TRIM( c1.user_identifier), ''),
            NULLIF(TRIM( c2.USER_ID_hctky), '')
        ) AS final_identifier,
        CASE
            WHEN c4.post_evar87 IS NOT NULL
             AND TRIM( c4.post_evar87) <> ''
            THEN 'cl4p_cl4c'
            WHEN c1.user_identifier IS NOT NULL
             AND TRIM( c1.user_identifier) <> ''
            THEN 'USER_ID'
            WHEN c2.USER_ID_hctky IS NOT NULL
             AND TRIM( c2.USER_ID_hctky) <> ''
            THEN 'USER_ID_hctky'
            ELSE ''
        END AS identifier_source
    FROM all_distinct_visitor_id all_vis
    LEFT JOIN ps_prop_id c1
        ON all_vis.visitor_id = c1.visitor_id
    LEFT JOIN hctky c2
        ON all_vis.visitor_id = c2.visitor_id
    LEFT JOIN cl4p_cl4c c4
        ON all_vis.visitor_id = c4.visitor_id
),

consider_max2_finalidenitifier AS (
    SELECT
        visitor_id,
        COUNT(DISTINCT final_identifier) AS identifier_cnt
    FROM final_output_2
    WHERE (
        (USER_ID IS NOT NULL AND USER_ID <> '')
        OR (USER_ID_hctky IS NOT NULL AND USER_ID_hctky <> '')
        OR (cl4p_cl4c IS NOT NULL AND cl4p_cl4c <> '')
    )
    GROUP BY visitor_id
    HAVING COUNT(DISTINCT final_identifier) <= 2
       AND COUNT(DISTINCT final_identifier) > 0
)

SELECT DISTINCT
    fid.visitor_id,
    f2.final_identifier,
    f2.identifier_source
FROM consider_max2_finalidenitifier fid
INNER JOIN final_output_2 f2
    ON f2.visitor_id = fid.visitor_id
WHERE f2.identifier_source <> ''
