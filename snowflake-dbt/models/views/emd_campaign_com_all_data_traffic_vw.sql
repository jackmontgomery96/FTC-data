{{ config(materialized='view') }}

WITH
  COM_Traffic_Raw AS (
   SELECT
     (CASE WHEN ((client_opportunity_map_indicator = 1) AND (NOT (lower(d.domain_name) LIKE '%accenture%')) AND (NOT (lower(marketing_alias_name) LIKE '%accenture%')) AND (NOT (lower(d.domain_name) LIKE '%mckinsey%'))) THEN 'COM' WHEN ((lower(marketing_alias_name) LIKE '%mckinsey%') OR (lower(web_site_name) LIKE '%mckinsey%')) THEN 'MCK' WHEN ((lower(marketing_alias_name) LIKE '%deloitte%') OR (lower(web_site_name) LIKE '%deloitte%') OR (lower(marketing_alias_name) LIKE 'boston consulting%') OR (lower(web_site_name) LIKE 'bcg.%') OR (lower(web_site_name) LIKE 'bcgdv.%') OR ((lower(marketing_alias_name) LIKE 'bain%') AND ((lower(web_site_name) LIKE '%bain.%') OR (lower(web_site_name) LIKE '%bain-%'))) OR (lower(marketing_alias_name) LIKE '%accenture%') OR (lower(web_site_name) LIKE '%accenture%') OR (lower(marketing_alias_name) = 'ey') OR (lower(web_site_name) LIKE 'ey.%') OR (lower(marketing_alias_name) = 'pwc') OR (lower(web_site_name) LIKE 'pwc.%') OR (lower(marketing_alias_name) LIKE '%kpmg%') OR (lower(web_site_name) LIKE '%kpmg%')) THEN 'COMPETITORS' WHEN (audience_category_name = 'Education') THEN 'EDUCATION' WHEN (audience_category_name = 'Government') THEN 'GOVERNMENT' WHEN (revenue_range_category IN ('$1 - $1M', '$1M - $5M', '$5M - $10M', '$10M - $25M', '$25M - $50M', '$50M - $100M', '$100M - $250M', '$250M - $500M', '$500M - $1B')) THEN 'BELOW 1B$' WHEN (revenue_range_category IN ('$1B - $2.5B', '$2.5B - $5B', 'Over $5B')) THEN 'OVER 1B$' ELSE 'OTHER (SMB/MidMarket)' END) BusinessGroup
   , visitor_id
   , dt
   , sitecore_evar_id
   , (CASE WHEN (post_page_event = 0) THEN 1 ELSE 0 END) PV
   , COALESCE(NULLIF(campaign_id_evar_text, ''), post_evar139) campaign_id
   , lower(trim(campaign_id_evar_text)) _campaign_id_evar_text_trim
   , lower(trim(article_source_evar_name)) _article_source_evar_name_trim
   , lower(trim(page_type_evar_name)) _page_type_evar_name_trim
   , lower(trim(site_section_2_evar_name)) _site_section_2_evar_name_trim
   , lower(trim(site_section_4_evar_name)) _site_section_4_evar_name_trim
   , page_url_text
   FROM
     (WEB_HIT_DATA w
   LEFT JOIN (
      SELECT *
      FROM
        (
         SELECT
           o.organization_name
         , d.domain_name
         , o.client_opportunity_map_indicator
         , row_number() OVER (PARTITION BY domain_name ORDER BY o.client_opportunity_map_indicator DESC) rn
         FROM
           (organization_domain_reference d
         INNER JOIN (
            SELECT
              organization_name
            , organization_identifier
            , (CASE WHEN (organization_identifier IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0')) THEN 0 ELSE client_opportunity_map_indicator END) client_opportunity_map_indicator
            FROM
              organization_account
         )  o ON (o.organization_identifier = d.account_identifier))
      )  t
      WHERE (rn = 1)
   )  d ON (lower(w.web_site_name) = lower(d.domain_name)))
   WHERE ((exclude_hit = 0) AND (NOT (hit_source IN (5, 7, 8, 9))) AND (marketing_alias_name IS NOT NULL) AND (user_server IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com')) AND (trim(marketing_alias_name) <> '') AND (marketing_alias_name <> '" "') AND ((post_evar88 IS NULL) OR (NOT (post_evar88 IN ('iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)')))) AND (last_touch_marketing_channel_name = 'Email') AND (NOT (browser_id IN (4013648986, 4201132029, 1132913199, 1810262866))))
) 
, COM_global_Traffic_Base AS (
   SELECT
     dt
   , campaign_id
   , BusinessGroup
   , count(DISTINCT visitor_id) readers
   , sum(PV) PV
   FROM
     COM_Traffic_Raw
   GROUP BY dt, BusinessGroup, campaign_id
) 
, COM_insights_Traffic_Base AS (
   SELECT
     dt
   , campaign_id
   , BusinessGroup
   , count(DISTINCT visitor_id) readers
   , sum(PV) PV
   FROM
     COM_Traffic_Raw
   WHERE (((lower(trim(_campaign_id_evar_text_trim)) <> 'app') OR (campaign_id IS NOT NULL)) AND (lower(trim(_article_source_evar_name_trim)) <> 'mgi in the news') AND ((_page_type_evar_name_trim IN ('article', 'mq page', 'mgi page', 'article - about us')) OR (_site_section_2_evar_name_trim = 'featured-insights') OR ((_site_section_4_evar_name_trim = 'our-insights') AND (_site_section_2_evar_name_trim IN ('industries', 'business-functions', 'capabilities'))) OR (page_url_text LIKE '%www.mckinsey.com/~/media/mckinsey/email%')))
   GROUP BY dt, BusinessGroup, campaign_id
) 
SELECT
  g.dt
, g.campaign_id
, COALESCE(i.readers, 0) com_insights_readers
, COALESCE(i.PV, 0) com_insights_reads
, g.readers com_global_readers
, g.PV com_global_reads
FROM
  (COM_global_Traffic_Base g
LEFT JOIN COM_insights_Traffic_Base i ON ((i.dt = g.dt) AND (i.campaign_id = g.campaign_id) AND (i.BusinessGroup = g.BusinessGroup)))
WHERE (g.BusinessGroup = 'COM')
