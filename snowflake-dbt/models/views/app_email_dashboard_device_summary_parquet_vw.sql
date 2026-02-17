{{ config(materialized='view') }}

WITH metadata_info AS (
    SELECT
        'App Article' AS source_name,
        sitecore_id
    FROM article_info
    WHERE title_text <> ''
    
    UNION ALL
    
    SELECT
        CASE 
            WHEN SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions') 
            THEN 'App Blog'
            WHEN SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog' 
            THEN 'App NAM Blog'
            ELSE 'App Blog' 
        END AS source_name,
        sitecore_identifier AS sitecore_id
    FROM sitecore_blog_info
    WHERE blog_title_text <> ''
    
    UNION ALL
    
    SELECT
        'App UB_Page' AS source_name,
        sitecore_id
    FROM sitecore_ub_info
    WHERE title <> '' 
        AND (content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page') 
             OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights') 
             OR (SPLIT_PART(full_page_url, '/', 6) = 'our-insights' 
                 AND SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')))
),

total_read_app AS (
    SELECT
        dt,
        SUM(CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END) AS article_page_view
    FROM app_hit_data h
    INNER JOIN metadata_info m 
        ON REPLACE(REPLACE(h.sitecore_evar_id, '{', ''), '}', '') = m.sitecore_id
    WHERE sitecore_evar_id <> '' 
        AND exclude_hit = 0 
        AND hit_source NOT IN (5, 7, 8, 9) 
        AND device_type <> '' 
        AND last_touch_channel_name = 'Email'
    GROUP BY dt
),

app_insights_reads AS (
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
        SUM(CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END) AS article_page_view_insights
    FROM app_hit_data h
    INNER JOIN metadata_info m 
        ON REPLACE(REPLACE(h.sitecore_evar_id, '{', ''), '}', '') = m.sitecore_id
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
    GROUP BY device_type, dt, newsletter_name
),

app_device_reads_detail AS (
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
        SUM(CASE WHEN article_view_event_indicator = 1 THEN 1 ELSE 0 END) AS article_page_view
    FROM app_hit_data h
    INNER JOIN metadata_info m 
        ON REPLACE(REPLACE(h.sitecore_evar_id, '{', ''), '}', '') = m.sitecore_id
    WHERE sitecore_evar_id <> '' 
        AND exclude_hit = 0 
        AND hit_source NOT IN (5, 7, 8, 9) 
        AND device_type <> '' 
        AND last_touch_channel_name = 'Email'
    GROUP BY device_type, dt, newsletter_name
),

app_hit_device_final AS (
    SELECT
        a.dt,
        a.device_type,
        a.newsletter_name,
        SUM(a.article_page_view) AS device_page_view_count,
        SUM(b.article_page_view_insights) AS insights_page_view_count,
        SUM(cl_data.cl_page_view) AS insights_cl_reads
    FROM app_device_reads_detail a
    LEFT JOIN app_insights_reads b 
        ON a.dt = b.dt 
        AND a.device_type = b.device_type 
        AND a.newsletter_name = b.newsletter_name
    LEFT JOIN {{ ref('app_emd_device_cl_data_vw') }} cl_data 
        ON a.dt = cl_data.dt 
        AND a.device_type = cl_data.device_type 
        AND a.newsletter_name = cl_data.newsletter_name
    GROUP BY a.device_type, a.dt, a.newsletter_name
)

SELECT
    f.dt,
    f.device_type,
    f.newsletter_name,
    t.article_page_view AS total_reads,
    f.device_page_view_count,
    f.insights_page_view_count,
    f.insights_cl_reads
FROM app_hit_device_final f
LEFT JOIN total_read_app t ON f.dt = t.dt
