{{ config(materialized='view') }}

WITH distinct_visitor AS (
    SELECT DISTINCT visitor_id
    FROM web_hit_data
    WHERE exclude_hit = 0
        AND NOT (hit_source IN (5, 7, 8, 9))
        AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
        AND (
            NOT (post_evar88 IN (
                'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
                'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
                'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
            ))
            OR post_evar88 IS NULL
        )
        -- AND LOWER(site_section_2_evar_name) <> 'alumni'
        AND (psid_evar_id IS NOT NULL OR (SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1) != ''))
)
, final_data as (
SELECT DISTINCT
    h.visitor_id,
    CAST(h.psid_evar_id AS STRING) AS user_identifier
FROM web_hit_data h
INNER JOIN distinct_visitor fv ON h.visitor_id = fv.visitor_id
UNION ALL
SELECT DISTINCT
    j.visitor_id,
    CASE
        WHEN LENGTH(SPLIT_PART(SPLIT_PART(j.url_parameters_evar_text, '&hctky=', 2), '&', 1)) <= 8
           AND SPLIT_PART(SPLIT_PART(j.url_parameters_evar_text, '&hctky=', 2), '&', 1) <> '1'
        THEN CAST(SPLIT_PART(SPLIT_PART(j.url_parameters_evar_text, '&hctky=', 2), '&', 1) AS STRING)
        ELSE '0'
    END AS user_identifier
FROM web_hit_data j
INNER JOIN distinct_visitor fv ON j.visitor_id = fv.visitor_id
)
select distinct visitor_id, user_identifier from final_data where USER_IDENTIFIER != '' and USER_IDENTIFIER is not null and USER_IDENTIFIER != '0'
