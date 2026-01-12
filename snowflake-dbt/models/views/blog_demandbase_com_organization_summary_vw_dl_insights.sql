{{ config(materialized='view') }}

WITH
  org_from_vuture AS (
   SELECT
     organization_name,
     client_opportunity_map_indicator,
     organization_identifier
   FROM marketing_activity ma
   INNER JOIN (
      SELECT
        c.transform_company_name,
        CASE WHEN o.organization_identifier IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0') THEN 0 ELSE o.client_opportunity_map_indicator END AS client_opportunity_map_indicator,
        o.organization_name,
        o.organization_identifier,
        c.organization_identifier AS cont_org_identifier,
        c.contact_identifier
      FROM organization_contact c
      LEFT JOIN organization_account o ON o.organization_identifier = c.transform_organization_identifier
   ) c ON c.contact_identifier = ma.clientlink_contact_identifier
), 
vuture_org_count AS (
   SELECT
     organization_identifier,
     organization_name,
     client_opportunity_map_indicator,
     COUNT(*) AS pv
   FROM org_from_vuture
   GROUP BY organization_identifier, organization_name, client_opportunity_map_indicator
), 
organization_data AS (
   SELECT
     CASE WHEN v.organization_identifier IS NULL THEN o.organization_name ELSE v.organization_name END AS organization_name,
     CASE WHEN v.organization_identifier IS NULL THEN o.client_opportunity_map_indicator ELSE v.client_opportunity_map_indicator END AS client_opportunity_map_indicator,
     CASE WHEN v.organization_identifier IS NULL THEN o.organization_identifier ELSE v.organization_identifier END AS organization_identifier,
     CASE WHEN v.organization_identifier IS NULL THEN 0 ELSE v.pv END AS vuture_page_view
   FROM (
      SELECT
        organization_name,
        organization_identifier,
        CASE WHEN organization_identifier IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0') THEN 0 ELSE client_opportunity_map_indicator END AS client_opportunity_map_indicator
      FROM organization_account
   ) o
   LEFT JOIN vuture_org_count v ON o.organization_identifier = v.organization_identifier
), 
organization_domain AS (
   SELECT *
   FROM (
      SELECT
        o.organization_name,
        d.domain_name,
        o.client_opportunity_map_indicator,
        vuture_page_view,
        ROW_NUMBER() OVER (PARTITION BY domain_name ORDER BY o.client_opportunity_map_indicator DESC, vuture_page_view DESC, o.organization_name ASC) AS rn
      FROM organization_domain_reference d
      INNER JOIN organization_data o ON o.organization_identifier = d.account_identifier
   ) v
   WHERE v.rn = 1
) 
SELECT
  source_name,
  sitecore_evar_id,
  blog_title_text AS blog_title,
  organization_name,
  SUM(pv) AS page_view
FROM (
   SELECT
     source_name,
     d.organization_name,
     visitor_id,
     sitecore_evar_id,
     title_text AS blog_title_text,
     dt,
     CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END AS PV
   FROM web_hit_data w
   LEFT JOIN organization_domain d ON LOWER(w.web_site_name) = LOWER(d.domain_name)
   INNER JOIN (
      SELECT
        CASE WHEN SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions') THEN 'Blog' 
             WHEN SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog' THEN 'NAM Blog' 
             ELSE 'Blog' END AS source_name,
        sitecore_identifier AS sitecore_id,
        blog_title_text AS title_text
      FROM sitecore_blog_info
      WHERE blog_title_text <> ''
      
      UNION ALL 
      
      SELECT
        'UB_Page' AS source_name,
        sitecore_id,
        title AS title_text
      FROM sitecore_ub_info
      WHERE title <> '' 
        AND (content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')
             OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights')
             OR (SPLIT_PART(full_page_url, '/', 6) = 'our-insights' AND SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities')))
   ) bi ON w.sitecore_evar_id = bi.sitecore_id
   WHERE client_opportunity_map_indicator = 1
     AND NOT LOWER(d.domain_name) LIKE '%accenture%'
     AND NOT LOWER(w.marketing_alias_name) LIKE '%accenture%'
     AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
     AND dt >= '2021-03-15'
     AND exclude_hit = 0
     AND hit_source NOT IN (5, 7, 8, 9)
     AND marketing_alias_name IS NOT NULL
     AND marketing_alias_name <> ' '
     AND marketing_alias_name <> ''
     AND marketing_alias_name <> '" "'
     AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') OR post_evar88 IS NULL)
) X
GROUP BY source_name, sitecore_evar_id, blog_title_text, organization_name;