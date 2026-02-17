{{ config(materialized='view') }}

WITH visitor_data AS (
  SELECT
    dt,
    newsletter_name,
    campaign_id_evar_text,
    sitecore_evar_id,
    type,
    title_text,
    publication_date,
    BusinessGroup,
    COUNT(DISTINCT visitor_id) AS visitors,
    SUM(PV) AS PV
  FROM (
  SELECT
    CASE
      WHEN (
        client_opportunity_map_indicator = 1
        AND NOT (LOWER(d.domain_name) LIKE '%accenture%')
        AND NOT (LOWER(marketing_alias_name) LIKE '%accenture%')
        AND NOT (LOWER(d.domain_name) LIKE '%mckinsey%')
      ) THEN 'COM'
      WHEN (
        LOWER(marketing_alias_name) LIKE '%mckinsey%'
        OR LOWER(web_site_name) LIKE '%mckinsey%'
      ) THEN 'MCK'
      WHEN (
        LOWER(marketing_alias_name) LIKE '%deloitte%'
        OR LOWER(web_site_name) LIKE '%deloitte%'
        OR LOWER(marketing_alias_name) LIKE 'boston consulting%'
        OR LOWER(web_site_name) LIKE 'bcg.%'
        OR LOWER(web_site_name) LIKE 'bcgdv.%'
        OR (LOWER(marketing_alias_name) LIKE 'bain%' AND (LOWER(web_site_name) LIKE '%bain.%' OR LOWER(web_site_name) LIKE '%bain-%'))
        OR LOWER(marketing_alias_name) LIKE '%accenture%'
        OR LOWER(web_site_name) LIKE '%accenture%'
        OR LOWER(marketing_alias_name) = 'ey'
        OR LOWER(web_site_name) LIKE 'ey.%'
        OR LOWER(marketing_alias_name) = 'pwc'
        OR LOWER(web_site_name) LIKE 'pwc.%'
        OR LOWER(marketing_alias_name) LIKE '%kpmg%'
        OR LOWER(web_site_name) LIKE '%kpmg%'
      ) THEN 'COMPETITORS'
      WHEN audience_category_name = 'Education' THEN 'EDUCATION'
      WHEN audience_category_name = 'Government' THEN 'GOVERNMENT'
      WHEN revenue_range_category IN (
        '$1 - $1M', '$1M - $5M', '$5M - $10M', '$10M - $25M',
        '$25M - $50M', '$50M - $100M', '$100M - $250M',
        '$250M - $500M', '$500M - $1B'
      ) THEN 'BELOW 1B$'
      WHEN revenue_range_category IN (
        '$1B - $2.5B', '$2.5B - $5B', 'Over $5B'
      ) THEN 'OVER 1B$'
      ELSE 'OTHER (SMB/MidMarket)'
    END AS BusinessGroup,
    CASE
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-des-mip-mck' THEN 'n49_destacados'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-dni-mip-mck' THEN 'n44_intersection'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-ofl-mip-mck' THEN 'n43_leadingoff'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-cls-mip-mck' THEN 'n04_mckinsey_classics'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'fivefifty-eml-alt-mkq-mck' THEN 'n39_mckinsey_quarterly_five_fifity'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-nsl-mip-mck' THEN 'n02_highlights'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-onp-mip-mck' THEN 'n42_onpoint'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-rld-mip-mck' THEN 'n50_readersleaders'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-dre-mip-mck' THEN 'n46_dailyread'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-nxn-mip-mck' THEN 'n41_nextnormal'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-shl-mip-mck' THEN 'n40_shortlist'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-chr-mip-mck' THEN 'n47_charts'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-ttn-mip-mck' THEN 'n03_top_ten'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'sig-eml-nsl-mst-mck-ext---sig--' THEN 'n58_insights_to_impact'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-mtg-mip-mck' THEN 'n52_mind_the_gap'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-dtp-mip-mck' THEN 'n54_data_points'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) = 'other-eml-aeh-mip-mck' THEN 'n51_arabic_highlight'
      WHEN LTRIM(RTRIM(campaign_id_evar_text)) IN (
        'other-eml-alt-mip-mck', 'other-eml-alt-mkq-mck', 'other-eml-alt-mbl-mck',
        'other-eml-alt-mgi-mck', 'other-eml-alt-mcq-mck'
      ) THEN 'Alerts'
      ELSE 'Other'
    END AS newsletter_name,
    campaign_id_evar_text,
    type,
    dt,
    visitor_id,
    title_text,
    sitecore_evar_id,
    publication_date,
    CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS PV
  FROM (
    web_hit_data w
    LEFT JOIN (
      SELECT organization_name, domain_name, client_opportunity_map_indicator
      FROM (
        SELECT
          o.organization_name,
          d.domain_name,
          o.client_opportunity_map_indicator,
          ROW_NUMBER() OVER (PARTITION BY domain_name ORDER BY o.client_opportunity_map_indicator DESC) rn
        FROM organization_domain_reference d
        INNER JOIN (
          SELECT
            organization_name,
            organization_identifier,
            CASE WHEN organization_identifier IN (
              '0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0'
            ) THEN 0 ELSE client_opportunity_map_indicator END AS client_opportunity_map_indicator
          FROM organization_account
        ) o ON o.organization_identifier = d.account_identifier
      )
      WHERE rn = 1
    ) d ON LOWER(w.web_site_name) = LOWER(d.domain_name)
    INNER JOIN article_blog_ub_metadata_vw_dl_insights ai ON w.sitecore_evar_id = ai.sitecore_id
  )
  WHERE
    exclude_hit = 0
    AND NOT (hit_source IN (5, 7, 8, 9))
    AND dt >= '2023-01-01'
    AND marketing_alias_name IS NOT NULL
    AND LOWER(user_server) IN (
      'www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de',
      'covid-tracker.mckinsey.com', 'www.mckinsey.org'
    )
    AND TRIM(marketing_alias_name) <> ''
    AND marketing_alias_name <> '" "'
    AND (
      NOT (
        post_evar88 IN (
          'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp',
          'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp',
          'amazon-kendra', 'amazon-QBusiness',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
          'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
          'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
        )
      ) OR post_evar88 IS NULL
    )
  ) X
WHERE newsletter_name <> 'Other'
GROUP BY dt, newsletter_name, campaign_id_evar_text, sitecore_evar_id, type, title_text, publication_date, BusinessGroup
)

SELECT * FROM visitor_data
