{{ config(materialized='view') }}

SELECT
  source_name,
  sitecore_evar_id,
  blog_name,
  BusinessGroup,
  COUNT(DISTINCT visitor_id) AS visitors,
  SUM(pv) AS PV
FROM (
   SELECT
     (CASE 
        WHEN client_opportunity_map_indicator = 1 
             AND NOT (LOWER(d.domain_name) LIKE '%accenture%') 
             AND NOT (LOWER(marketing_alias_name) LIKE '%accenture%') 
             AND NOT (LOWER(d.domain_name) LIKE '%mckinsey%') 
        THEN 'COM' 
        WHEN LOWER(marketing_alias_name) LIKE '%mckinsey%' 
             OR LOWER(web_site_name) LIKE '%mckinsey%' 
        THEN 'MCK' 
        WHEN LOWER(marketing_alias_name) LIKE '%deloitte%' 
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
        THEN 'COMPETITORS' 
        WHEN audience_category_name = 'Education' 
        THEN 'EDUCATION' 
        WHEN audience_category_name = 'Government' 
        THEN 'GOVERNMENT' 
        WHEN revenue_range_category IN ('$1 - $1M', '$1M - $5M', '$5M - $10M', '$10M - $25M', '$25M - $50M', '$50M - $100M', '$100M - $250M', '$250M - $500M', '$500M - $1B') 
        THEN 'BELOW 1B$' 
        WHEN revenue_range_category IN ('$1B - $2.5B', '$2.5B - $5B', 'Over $5B') 
        THEN 'OVER 1B$' 
        ELSE 'OTHER (SMB/MidMarket)' 
      END) AS BusinessGroup,
     visitor_id,
     source_name,
     title_text AS blog_name,
     sitecore_evar_id,
     (CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS PV
   FROM web_hit_data w
   LEFT JOIN (
      SELECT *
      FROM (
         SELECT
           o.organization_name,
           d.domain_name,
           o.client_opportunity_map_indicator,
           ROW_NUMBER() OVER (PARTITION BY domain_name ORDER BY o.client_opportunity_map_indicator DESC) AS rn
         FROM organization_domain_reference d
         INNER JOIN (
            SELECT
              organization_name,
              organization_identifier,
              (CASE WHEN organization_identifier IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0') THEN 0 ELSE client_opportunity_map_indicator END) AS client_opportunity_map_indicator
            FROM organization_account
         ) o ON o.organization_identifier = d.account_identifier
      ) 
      WHERE rn = 1
   ) d ON LOWER(w.web_site_name) = LOWER(d.domain_name)
   INNER JOIN (
      SELECT
        (CASE 
           WHEN SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions') THEN 'Blog' 
           WHEN SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog' THEN 'NAM Blog' 
           ELSE 'Blog' 
         END) AS source_name,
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
   WHERE exclude_hit = 0 
     AND hit_source NOT IN (5, 7, 8, 9) 
     AND dt >= '2021-03-15' 
     AND marketing_alias_name IS NOT NULL 
     AND TRIM(marketing_alias_name) <> '' 
     AND marketing_alias_name <> '" "'
     AND (post_evar88 NOT IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)') 
          OR post_evar88 IS NULL)
) X
GROUP BY source_name, sitecore_evar_id, blog_name, BusinessGroup
ORDER BY BusinessGroup DESC, PV DESC
