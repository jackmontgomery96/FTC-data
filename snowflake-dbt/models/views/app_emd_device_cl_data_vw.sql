{{ config(materialized='view') }}

WITH app_hit_data_insights AS (
    SELECT
        dt,
        device_type,
        CASE 
            WHEN TRIM(campaign_name) IN ('other-eml-des-mip-mck', 'spansl-eml-nsl--mck-ext-----') 
            THEN 'n49_destacados'
            WHEN TRIM(campaign_name) = 'other-eml-dni-mip-mck' 
            THEN 'n44_intersection'
            WHEN TRIM(campaign_name) = 'other-eml-ofl-mip-mck' 
            THEN 'n43_leadingoff'
            WHEN TRIM(campaign_name) = 'other-eml-cls-mip-mck' 
            THEN 'n04_mckinsey_classics'
            WHEN TRIM(campaign_name) = 'fivefifty-eml-alt-mkq-mck' 
            THEN 'n39_mckinsey_quarterly_five_fifity'
            WHEN TRIM(campaign_name) = 'other-eml-nsl-mip-mck' 
            THEN 'n02_highlights'
            WHEN TRIM(campaign_name) IN ('other-eml-onp-mip-mck', 'omcknsl-eml-nsl--mck-ext-----') 
            THEN 'n42_onlymckinsey'
            WHEN TRIM(campaign_name) = 'other-eml-rld-mip-mck' 
            THEN 'n50_readersleaders'
            WHEN TRIM(campaign_name) = 'other-eml-dre-mip-mck' 
            THEN 'n46_dailyread'
            WHEN TRIM(campaign_name) = 'wkndrd-eml-nsl-mip-mck-ext-----' 
            THEN 'n46_weekendread'
            WHEN TRIM(campaign_name) = 'other-eml-nxn-mip-mck' 
            THEN 'n41_nextnormal'
            WHEN TRIM(campaign_name) = 'other-eml-shl-mip-mck' 
            THEN 'n40_shortlist'
            WHEN TRIM(campaign_name) = 'other-eml-chr-mip-mck' 
            THEN 'n47_charts'
            WHEN TRIM(campaign_name) = 'other-eml-ttn-mip-mck' 
            THEN 'n03_top_ten'
            WHEN TRIM(campaign_name) LIKE '%eml-nsl-mst-mck-ext%' 
            THEN 'n58_insights_to_impact'
            WHEN TRIM(campaign_name) = 'other-eml-mtg-mip-mck' 
            THEN 'n52_mind_the_gap'
            WHEN TRIM(campaign_name) = 'other-eml-dtp-mip-mck' 
            THEN 'n54_data_points'
            WHEN TRIM(campaign_name) IN ('other-eml-aeh-mip-mck', 'arbnsl-eml-nsl--mck-ext-----') 
            THEN 'n51_arabic_highlight'
            WHEN TRIM(campaign_name) = 'portnsl-eml-nsl--mck-ext-----' 
            THEN 'n56_destaques'
            WHEN TRIM(campaign_name) = 'moll-eml-alr--mck-ext---mfmck--n62-' 
            THEN 'n62_mckinseyonlives&legacies'
            WHEN TRIM(campaign_name) IN ('mangguide-eml-nsl--mck-ext--e1-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e2-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e4-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e3-emlguide--n59', 'probguide-eml-nsl--mck-ext--e1-emlguide--n59', 'excelguide-eml-nsl--mck-ext--e1-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e5-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e6-emlguide--n59', 'confirmguide-eml-nslreg--mck-ext--mangguide-emlguide--n59', 'mangguide-eml-nsl--mck-ext--e7-emlguide--n59') 
            THEN 'n59_managing_yourself_others'
            WHEN TRIM(campaign_name) IN ('confirmguide-eml-nslreg--mck-ext--excelguide-emlguide--n60', 'excelguide-eml-nsl--mck-ext--e2-emlguide--n60', 'excelguide-eml-nsl--mck-ext--e6-emlguide--n60', 'excelguide-eml-nsl--mck-ext--e5-emlguide--n60', 'excelguide-eml-nsl--mck-ext--e4-emlguide--n60') 
            THEN 'n60_excelling_as_a_leader'
            WHEN TRIM(campaign_name) = 'confirmguide-eml-nslreg--mck-ext--probguide-emlguide--n61' 
            THEN 'n61_problem_solving'
            WHEN TRIM(campaign_name) = 'davos2025-eml-alt-mck-pub-ext-2501--davosdaily----' 
            THEN 'n63_davos'
            WHEN TRIM(campaign_name) IN ('confirmguide-eml-nslreg--mck-ext--unstuckguide-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e2-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e3-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e4-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e5-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e6-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e7-emlguide--n64', 'unstuckguide-eml-nsl--mck-ext--e1-emlguide--n64') 
            THEN 'n64_getting_unstuck'
            WHEN TRIM(campaign_name) IN ('other-eml-alt-mip-mck', 'other-eml-alt-mkq-mck', 'other-eml-alt-mbl-mck', 'other-eml-alt-mgi-mck', 'other-eml-alt-mcq-mck', 'meetpartners-eml-alt-mck-pub-ext-2501----') 
            THEN 'Alerts'
            ELSE 'Other' 
        END AS newsletter_name,
        visitor_id,
        ps_prop_id AS psid,
        CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END AS article_page_view_insights
    FROM app_hit_data h
    WHERE sitecore_evar_id <> '' 
        AND exclude_hit = 0 
        AND hit_source NOT IN (5, 7, 8, 9) 
        AND device_type <> '' 
        AND last_touch_channel_name = 'Email' 
        AND (LOWER(TRIM(screen_name_evar_text)) LIKE 'blog%' 
             AND NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog author%' 
             AND NOT LOWER(TRIM(screen_name_evar_text)) LIKE 'blog date%'
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'global theme%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'collection%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'practice our insights%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'featured insights%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - featured insights%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - practices capabilities%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'mgi page%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - featured insights%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'mq page%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'book - featured insights%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'blog post - practices industries%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'report%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'practice insights topic%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'article - about us%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'book - practices capabilities%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'issue%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - practices capabilities%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'podcast%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'blog page - practices industries%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'book%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'office our insights%' 
             OR LOWER(TRIM(screen_name_evar_text)) LIKE 'book - practices industries%')
),

user_subscriptions AS (
    SELECT
        user_identifier,
        email_text
    FROM {{ ref('user_subscriptions_360_vw') }}
),

client_link AS (
    SELECT 
        cl.email_address_text AS cl_email_address_text
    FROM {{ ref('clientlink_data_360_vw') }} cl
),

joining_data_cte AS (
    SELECT
        app_data.device_type,
        app_data.newsletter_name,
        app_data.visitor_id,
        app_data.dt,
        app_data.article_page_view_insights AS page_view
    FROM app_hit_data_insights app_data
    INNER JOIN user_subscriptions 
        ON app_data.psid = user_subscriptions.user_identifier
    INNER JOIN client_link 
        ON user_subscriptions.email_text = client_link.cl_email_address_text
    WHERE app_data.psid IS NOT NULL
),

final_data_cte AS (
    SELECT DISTINCT
        device_type,
        newsletter_name,
        dt,
        visitor_id,
        page_view,
        ROW_NUMBER() OVER (PARTITION BY visitor_id ORDER BY dt DESC) AS rn
    FROM joining_data_cte
)

SELECT
    dt,
    device_type,
    newsletter_name,
    SUM(page_view) AS cl_page_view
FROM final_data_cte
WHERE rn = 1
GROUP BY dt, device_type, newsletter_name
