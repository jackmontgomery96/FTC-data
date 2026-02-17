{{ config(materialized='view') }}

WITH
metadata_info AS (
  SELECT 'Dotcom Article' AS source_name, sitecore_id
  FROM {{ ref('article_info') }}
  WHERE title_text <> ''

  UNION ALL

  SELECT
    CASE
      WHEN SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions') THEN 'Dotcom Blog'
      WHEN SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog' THEN 'Dotcom NAM Blog'
      ELSE 'Dotcom Blog'
    END AS source_name,
    sitecore_identifier AS sitecore_id
  FROM {{ ref('sitecore_blog_info') }}
  WHERE blog_title_text <> ''

  UNION ALL

  SELECT 'Dotcom UB_Page' AS source_name, sitecore_id
  FROM {{ ref('sitecore_ub_info') }}
  WHERE title <> ''
    AND (
      content_type_name IN (
        'Article','Article - About Us','Featured insights','MQ page','Impact Story',
        'Impact Stories','Report','MGI page','Case Study','Case Studies'
      )
      OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights')
      OR (
        SPLIT_PART(full_page_url, '/', 6) = 'our-insights'
        AND SPLIT_PART(full_page_url, '/', 4) IN ('industries','business-functions','capabilities')
      )
    )
),

hits_with_newsletter AS (
  SELECT
    a.*,
    CASE
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-des-mip-mck','spansl-eml-nsl--mck-ext-----','mgp_opr-eml-nsl-spansl-mgp-glb--') THEN 'n49_destacados'
      WHEN TRIM(campaign_id_evar_text) = 'other-eml-dni-mip-mck' THEN 'n44_intersection'
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-ofl-mip-mck','mgp_opr-eml-nsl-ofl-mgp-glb--','mgp_cfas-eml-nsl-ofl-mgp-glb--') THEN 'n43_leadingoff'
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-cls-mip-mck','mgp_opr-eml-nsl-cls-mgp-glb--','mgp_cfas-eml-nsl-cls-mgp-glb--') THEN 'n04_mckinsey_classics'
      WHEN TRIM(campaign_id_evar_text) IN ('mgp_cfas-eml-nsl-mkq-mgp-glb--','mgp_opr-eml-nsl-mkq-mgp-glb--') THEN 'N32_mckinsey_quaterly'
      WHEN TRIM(campaign_id_evar_text) IN ('fivefifty-eml-alt-mkq-mck','mgp_opr-eml-nsl-fivefifty-mgp-glb--','mgp_cfas-eml-nsl-fivefifty-mgp-glb--') THEN 'n39_mckinsey_quarterly_five_fifity'
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-nsl-mip-mck','mgp_opr-eml-nsl-mhl-mgp-glb--') THEN 'n02_highlights'
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-onp-mip-mck','mgp_opr-eml-nsl-omcknsl-mgp-glb--','mgp_cfas-eml-nsl-omcknsl-mgp-glb--') THEN 'n42_onlymckinsey'
      WHEN TRIM(campaign_id_evar_text) = 'omcknsl-eml-nsl--mck-ext-----' THEN 'n42_onlymckinsey'
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-rld-mip-mck','mgp_opr-eml-nsl-rld-mgp-glb--','mgp_cfas-eml-nsl-rld-mgp-glb--') THEN 'n50_readersleaders'
      WHEN TRIM(campaign_id_evar_text) LIKE '%dre%' OR TRIM(campaign_id_evar_text) LIKE '%wkndrd%' THEN 'n46_weekendread'
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-nxn-mip-mck','mgp_opr-eml-nsl-nxn-mgp-glb--') THEN 'n41_nextnormal'
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-shl-mip-mck','mgp_opr-eml-nsl-shl-mgp-glb--','mgp_cfas-eml-nsl-shl-mgp-glb--') THEN 'n40_shortlist'
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-chr-mip-mck','mgp_opr-eml-nsl-chr-mgp-glb--') THEN 'n47_charts'
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-ttn-mip-mck','mgp_opr-eml-nsl-ttn-mgp-glb--') THEN 'n03_top_ten'
      WHEN TRIM(campaign_id_evar_text) LIKE '%eml-nsl-mst-mck-ext%' THEN 'n58_insights_to_impact'
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-mtg-mip-mck','mgp_opr-eml-nsl-mtg-mgp-glb--') THEN 'n52_mind_the_gap'
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-dtp-mip-mck','mgp_opr-eml-nsl-dtp-mgp-glb--') THEN 'n54_data_points'
      WHEN TRIM(campaign_id_evar_text) IN ('other-eml-aeh-mip-mck','arbnsl-eml-nsl--mck-ext-----','mgp_opr-eml-nsl-arbnsl-mgp-glb--') THEN 'n51_arabic_highlight'
      WHEN TRIM(campaign_id_evar_text) IN ('portnsl-eml-nsl--mck-ext-----','mgp_opr-eml-nsl-portnsl-mgp-glb--') THEN 'n56_destaques'
      WHEN TRIM(campaign_id_evar_text) IN ('moll-eml-alr--mck-ext---mfmck--n62-','mgp_opr-eml-nsl-moll-mgp-glb--') THEN 'n62_mckinseyonlives&legacies'
      WHEN TRIM(campaign_id_evar_text) LIKE '%excelguide%' THEN 'n60_excelling_as_a_leader'
      WHEN TRIM(campaign_id_evar_text) LIKE '%probguide%' THEN 'n61_problem_solving'
      WHEN TRIM(campaign_id_evar_text) = 'davos2025-eml-alt-mck-pub-ext-2501--davosdaily----' THEN 'n63_davos'
      WHEN TRIM(campaign_id_evar_text) IN (
        'confirmguide-eml-nslreg--mck-ext--unstuckguide-emlguide--n64',
        'unstuckguide-eml-nsl--mck-ext--e2-emlguide--n64',
        'unstuckguide-eml-nsl--mck-ext--e3-emlguide--n64',
        'unstuckguide-eml-nsl--mck-ext--e4-emlguide--n64',
        'unstuckguide-eml-nsl--mck-ext--e5-emlguide--n64',
        'unstuckguide-eml-nsl--mck-ext--e6-emlguide--n64',
        'unstuckguide-eml-nsl--mck-ext--e7-emlguide--n64',
        'unstuckguide-eml-nsl--mck-ext--e1-emlguide--n64',
        'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_1',
        'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_2',
        'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_3',
        'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_4',
        'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_5',
        'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_6',
        'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_7',
        'mgp_opr-eml-gui-unstuckguide-mgp-glb--em_nslreg'
      ) THEN 'n64_getting_unstuck'
      WHEN TRIM(campaign_id_evar_text) LIKE '%eml-alt%' THEN 'Alerts'
      ELSE 'Other'
    END AS newsletter_name
  FROM {{ ref('web_hit_data') }} a
),

insights_total_reads_web AS (
  SELECT
    a.dt,
    'Insights' AS section,
    a.newsletter_name,
    a.previous_page_evar_text,
    SUM(CASE WHEN a.post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count,
    SUM(CASE WHEN a.post_page_event = 0 AND (a.previous_page_evar_text = '' OR a.previous_page_evar_text IS NULL) THEN 1 ELSE 0 END) AS direct_page_view_count,
    SUM(
      CASE WHEN a.post_page_event = 0
         AND a.previous_page_evar_text = a.page_evar_name
         AND (a.previous_page_evar_text IS NOT NULL OR a.previous_page_evar_text <> '')
      THEN 1 ELSE 0 END
    ) AS refreshed_page_view_count
  FROM hits_with_newsletter a
  INNER JOIN metadata_info m
    ON TRIM(a.sitecore_evar_id) = TRIM(m.sitecore_id)
  WHERE
    a.sitecore_evar_id <> ''
    AND LOWER(a.site_section_2_evar_name) <> 'alumni'
    AND a.last_touch_marketing_channel_name = 'Email'
    AND LOWER(a.user_server) IN ('www.mckinsey.com','www.mckinsey.com.br','www.mckinsey.de','covid-tracker.mckinsey.com','www.mckinsey.org')
    AND a.last_touch_marketing_channel_name <> ''
    AND a.device_type <> ''
    AND (
      a.post_evar88 IS NULL OR a.post_evar88 NOT LIKE 'Mozilla/%' OR a.post_evar88 NOT IN (
        'iPhone MckinseyInsightsApp','Android Mobile MckinseyInsightsApp','iPad MckinseyInsightsApp','MckinseyInsightsApp','Android MckinseyInsightsApp',
        'amazon-kendra','amazon-QBusiness'
      )
    )
    AND (
      (
        (LOWER(TRIM(a.campaign_id_evar_text)) <> 'app' OR LOWER(TRIM(a.campaign_id_evar_text)) IS NULL)
        AND (
          LOWER(TRIM(a.page_type_evar_name)) IN ('article','mq page','mgi page','article - about us')
          OR LOWER(TRIM(a.site_section_2_evar_name)) = 'featured-insights'
          OR (
            LOWER(TRIM(a.site_section_4_evar_name)) = 'our-insights'
            AND LOWER(TRIM(a.site_section_2_evar_name)) IN ('industries','business-functions','capabilities')
          )
        )
      )
      OR a.page_url_text LIKE '%www.mckinsey.com/~/media/mckinsey/email%'
    )
  GROUP BY a.dt, a.newsletter_name, a.previous_page_evar_text
)

SELECT
  dt,
  section,
  newsletter_name,
  previous_page_evar_text,
  page_view_count,
  direct_page_view_count,
  refreshed_page_view_count
FROM insights_total_reads_web

UNION

SELECT
  dt,
  section,
  newsletter_name,
  previous_page_evar_text,
  SUM(page_views) AS page_view_count,
  SUM(direct_page_view) AS direct_page_view_count,
  SUM(refreshed_page_view) AS refreshed_page_view_count
FROM (
  SELECT
    dt,
    'New at McKinsey Blog' AS section,
    newsletter_name,
    previous_page_evar_text,
    CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS page_views,
    CASE WHEN post_page_event = 0 AND (previous_page_evar_text = '' OR previous_page_evar_text IS NULL) THEN 1 ELSE 0 END AS direct_page_view,
    CASE WHEN post_page_event = 0
          AND previous_page_evar_text = page_evar_name
          AND (previous_page_evar_text IS NOT NULL OR previous_page_evar_text <> '')
    THEN 1 ELSE 0 END AS refreshed_page_view
  FROM hits_with_newsletter
  WHERE
    LOWER(user_server) IN ('www.mckinsey.com','www.mckinsey.com.br','www.mckinsey.de','covid-tracker.mckinsey.com','www.mckinsey.org')
    AND last_touch_marketing_channel_name = 'Email'
    AND LOWER(site_section_2_evar_name) = 'about-us'
    AND LOWER(site_section_3_evar_name) = 'new-at-mckinsey-blog'
    AND (
      post_evar88 IS NULL OR post_evar88 NOT LIKE 'Mozilla/%' OR post_evar88 NOT IN (
        'iPhone MckinseyInsightsApp','Android Mobile MckinseyInsightsApp','iPad MckinseyInsightsApp','MckinseyInsightsApp','Android MckinseyInsightsApp',
        'amazon-kendra','amazon-QBusiness'
      )
    )

  UNION ALL

  SELECT
    dt,
    CASE
      WHEN (LOWER(page_name) = 'home|mckinsey and company'
        OR sitecore_evar_id = '367E4041-0C4A-4A6D-99D7-7D83F5A73EA7'
        OR LOWER(page_name) = 'page: homepage'
        OR LOWER(page_name) = 'home page') THEN 'Home'
      WHEN page_type_evar_name = 'Expertise' THEN 'practice'
      WHEN page_type_evar_name LIKE 'Practice%' THEN 'practice'
      WHEN (
        (LOWER(page_type_evar_name) IN ('blog post','blog post - practices capabilities','blog post - practices industries')
          AND LOWER(site_section_2_evar_name) IN ('business-functions','industries','capabilities'))
        OR LOWER(page_type_evar_name) IN ('blog post - practices capabilities','blog post - practices industries')
      ) THEN 'practice'
      WHEN (
        LOWER(site_section_2_evar_name) = 'client_service'
        AND (site_section_3_evar_name IS NOT NULL OR site_section_3_evar_name <> '')
        AND NOT (LOWER(page_name) LIKE 'latest thinking:%')
        AND NOT (LOWER(page_name) LIKE 'people:%')
      ) THEN 'practice'
      WHEN page_type_evar_name LIKE 'Office%' THEN 'Country'
      WHEN page_type_evar_name = 'Locations home' THEN 'Country'
      WHEN (
        LOWER(site_section_2_evar_name) IN ('global_locations','global-locations')
        AND NOT (
          LOWER(page_name) LIKE 'latest thinking:%'
          OR LOWER(page_name) LIKE 'latest thinking -%'
          OR LOWER(page_name) LIKE 'contact us%'
          OR LOWER(page_name) LIKE 'people:%'
          OR LOWER(page_name) LIKE 'people|%'
          OR LOWER(page_name) LIKE 'careers - profile:%'
          OR LOWER(page_name) LIKE '%our-people%'
          OR LOWER(page_name) LIKE '%people%'
          OR LOWER(page_name) LIKE '%latest-thinking%'
          OR LOWER(page_name) LIKE '%profiles%'
          OR LOWER(page_name) LIKE '%career-profiles%'
          OR LOWER(page_name) LIKE '%careers-profiles%'
          OR LOWER(page_name) LIKE '%recruiting-profiles%'
          OR LOWER(page_name) LIKE '%operations-profiles%'
          OR LOWER(page_name) LIKE '%intern-profiles%'
          OR LOWER(page_name) LIKE '%bto_profiles%'
          OR LOWER(page_name) LIKE '%contact-us%'
        )
      ) THEN 'Country'
      WHEN (
        LOWER(page_name) LIKE 'people:%'
        OR LOWER(page_name) LIKE 'people|%'
        OR LOWER(page_name) LIKE 'careers-profile'
        OR LOWER(page_name) LIKE '%our-people%'
        OR LOWER(page_name) LIKE 'people'
      ) THEN 'People profiles'
      WHEN LOWER(site_section_2_evar_name) = 'careers' THEN 'Careers'
      WHEN (
        LOWER(page_type_evar_name) = 'impact story'
        OR LOWER(page_evar_name) LIKE 'impact story|%'
        OR LOWER(page_name) LIKE 'impact story|%'
        OR sitecore_evar_id = 'A395887A-E90C-42AA-AF2C-0E18C379C64E'
      ) THEN 'Case Studies'
      WHEN (
        LOWER(page_name) LIKE 'about us%'
        OR LOWER(site_section_2_evar_name) = 'about-us'
        OR LOWER(page_type_evar_name) LIKE 'about us%'
        OR sitecore_evar_id = 'A395887A-E90C-42AA-AF2C-0E18C379C64E'
      ) THEN 'About us'
      WHEN (
        LOWER(page_name) = 'search|search'
        OR sitecore_evar_id = 'B2494B39-15AC-4E9F-9534-1DD0F95D790E'
        OR LOWER(page_name) = 'page: search'
      ) THEN 'Search'
      WHEN LOWER(site_section_2_evar_name) = 'mgi' THEN 'MGI'
      WHEN LOWER(site_section_2_evar_name) = 'mhi' THEN 'MHI'
      ELSE ''
    END AS section,
    newsletter_name,
    previous_page_evar_text,
    CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS page_views,
    CASE WHEN post_page_event = 0 AND (previous_page_evar_text = '' OR previous_page_evar_text IS NULL) THEN 1 ELSE 0 END AS direct_page_view,
    CASE WHEN post_page_event = 0
          AND previous_page_evar_text = page_evar_name
          AND (previous_page_evar_text IS NOT NULL OR previous_page_evar_text <> '')
    THEN 1 ELSE 0 END AS refreshed_page_view
  FROM hits_with_newsletter
  WHERE
    LOWER(user_server) IN ('www.mckinsey.com','www.mckinsey.com.br','www.mckinsey.de','covid-tracker.mckinsey.com','www.mckinsey.org')
    AND last_touch_marketing_channel_name = 'Email'
    AND LOWER(TRIM(site_section_2_evar_name)) <> 'alumni'
    AND NOT(LOWER(page_type_evar_name) IN ('article','article - about us'))
    AND (
      post_evar88 IS NULL OR post_evar88 NOT LIKE 'Mozilla/%' OR post_evar88 NOT IN (
        'iPhone MckinseyInsightsApp','Android Mobile MckinseyInsightsApp','iPad MckinseyInsightsApp','MckinseyInsightsApp','Android MckinseyInsightsApp',
        'amazon-kendra','amazon-QBusiness'
      )
    )
)
WHERE section <> ''
GROUP BY dt, section, newsletter_name, previous_page_evar_text

ORDER BY dt DESC
