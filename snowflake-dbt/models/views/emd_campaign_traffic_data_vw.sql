{{ config(materialized='view') }}

WITH insight_reads AS (
    SELECT
        deployment_id_epsilon_evar_id,
        dt,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS insight_reads
    FROM web_hit_data
    WHERE
        exclude_hit = 0
        AND dt >= '2024-01-01'
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LOWER(site_section_2_evar_name) <> 'alumni'
        AND LOWER(user_server) IN (
            'www.mckinsey.com',
            'www.mckinsey.com.br',
            'www.mckinsey.de',
            'covid-tracker.mckinsey.com'
        )
        AND (
            (
                post_evar88 IS NULL
                OR (
                    post_evar88 NOT IN (
                        'iPhone MckinseyInsightsApp',
                        'Android Mobile MckinseyInsightsApp',
                        'iPad MckinseyInsightsApp',
                        'MckinseyInsightsApp',
                        'Android MckinseyInsightsApp',
                        'amazon-kendra',
                        'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
                    )
                    AND browser_id NOT IN (
                        4013648986, 4201132029, 1132913199, 1810262866
                    )
                )
            )
        )
        AND (
            (
                LOWER(TRIM(campaign_id_evar_text)) <> 'app'
                AND (
                    LOWER(TRIM(page_type_evar_name)) IN (
                        'article', 'mq page', 'mgi page', 'article - about us'
                    )
                    OR LOWER(TRIM(site_section_2_evar_name)) = 'featured-insights'
                    OR (
                        LOWER(TRIM(site_section_4_evar_name)) = 'our-insights'
                        AND LOWER(TRIM(site_section_2_evar_name)) IN (
                            'industries', 'business-functions', 'capabilities'
                        )
                    )
                )
            )
            OR page_url_text LIKE '%www.mckinsey.com/~/media/mckinsey/email%'
        )
        AND last_touch_marketing_channel_name = 'Email'
    GROUP BY
        1,2
),
global_reads AS (
    SELECT
        deployment_id_epsilon_evar_id,
        dt,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS global_reads
    FROM web_hit_data
    WHERE
        exclude_hit = 0
        AND dt >= '2026-01-01'
        AND hit_source NOT IN (5, 7, 8, 9)
        AND LOWER(site_section_2_evar_name) <> 'alumni'
        AND LOWER(user_server) IN (
            'www.mckinsey.com',
            'www.mckinsey.com.br',
            'www.mckinsey.de',
            'covid-tracker.mckinsey.com'
        )
        AND (
            (
                post_evar88 IS NULL
                OR (
                    post_evar88 NOT IN (
                        'iPhone MckinseyInsightsApp',
                        'Android Mobile MckinseyInsightsApp',
                        'iPad MckinseyInsightsApp',
                        'MckinseyInsightsApp',
                        'Android MckinseyInsightsApp',
                        'amazon-kendra',
                        'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
                    )
                    AND browser_id NOT IN (
                        4013648986, 4201132029, 1132913199, 1810262866
                    )
                )
            )
        )
        AND last_touch_marketing_channel_name = 'Email'
    GROUP BY
        1,2
)
SELECT
    g.dt,
    g.deployment_id_epsilon_evar_id,
    g.global_reads,
    i.insight_reads,
    com.com_reads
FROM global_reads g
LEFT JOIN insight_reads i
    ON g.deployment_id_epsilon_evar_id = i.deployment_id_epsilon_evar_id
   AND g.dt = i.dt
LEFT JOIN emd_campaign_com_data_vw com
    ON g.deployment_id_epsilon_evar_id = com.deployment_id_epsilon_evar_id
   AND g.dt = com.dt
