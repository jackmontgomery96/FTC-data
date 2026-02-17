{{ config(materialized='view') }}

WITH nullpsid AS (
    SELECT DISTINCT
        a.visitor_id,
        CAST(a.psid_evar_id AS STRING) AS user_identifier
    FROM web_hit_data a
    WHERE a.psid_evar_id IS NOT NULL
      AND a.exclude_hit = 0
      AND NOT (a.hit_source IN (5, 7, 8, 9))
      AND LOWER(a.site_section_2_evar_name) <> 'alumni'
      AND LOWER(a.user_server) IN (
            'www.mckinsey.com',
            'www.mckinsey.com.br',
            'www.mckinsey.de',
            'covid-tracker.mckinsey.com',
            'www.mckinsey.org')
      AND (
          NOT (a.post_evar88 IN (
            'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp',
            'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +)',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +)'
          )) OR a.post_evar88 IS NULL
      )
      AND (
          (LOWER(TRIM(a.campaign_id_evar_text)) <> 'app')
          OR (LOWER(TRIM(a.campaign_id_evar_text)) IS NULL)
      )
    UNION
    SELECT DISTINCT
        a.visitor_id,
        CASE
          WHEN a.psid_evar_id IS NULL
            AND LENGTH(SPLIT_PART(SPLIT_PART(a.url_parameters_evar_text, '&hctky=', 2), '&', 1)) <= 8
            THEN CAST(SPLIT_PART(SPLIT_PART(a.url_parameters_evar_text, '&hctky=', 2), '&', 1) AS STRING)
          ELSE ''
        END AS user_identifier
    FROM web_hit_data a
    WHERE a.psid_evar_id IS NULL
      AND NOT (a.hit_source IN (5, 7, 8, 9))
      AND LOWER(a.site_section_2_evar_name) <> 'alumni'
      AND LOWER(a.user_server) IN (
            'www.mckinsey.com',
            'www.mckinsey.com.br',
            'www.mckinsey.de',
            'covid-tracker.mckinsey.com',
            'www.mckinsey.org')
      AND (
          NOT (a.post_evar88 IN (
            'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp',
            'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +)',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +)'
          )) OR a.post_evar88 IS NULL
      )
      AND (
          (LOWER(TRIM(a.campaign_id_evar_text)) <> 'app')
          OR (LOWER(TRIM(a.campaign_id_evar_text)) IS NULL)
      )
),
historicaldata AS (
    SELECT DISTINCT
        a.visitor_id,
        a.psid_evar_id,
        CASE
            WHEN b.user_identifier = '' THEN CAST(a.psid_evar_id AS STRING) ELSE b.user_identifier
        END AS psidnew,
        b.user_identifier
    FROM web_hit_data a
    INNER JOIN nullpsid b ON a.visitor_id = b.visitor_id
),
considerpsidlessthanequalto2 AS (
    SELECT
        visitor_id,
        COUNT(DISTINCT psidnew) AS psid_count
    FROM historicaldata
    GROUP BY visitor_id
    HAVING COUNT(DISTINCT psidnew) <= 2 AND COUNT(DISTINCT psidnew) > 0
)
SELECT DISTINCT
    hd.visitor_id,
    hd.psidnew AS user_identifier
FROM historicaldata hd
INNER JOIN considerpsidlessthanequalto2 fid ON hd.visitor_id = fid.visitor_id
WHERE hd.psidnew <> ''
