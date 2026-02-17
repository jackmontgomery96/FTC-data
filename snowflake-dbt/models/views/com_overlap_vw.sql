{{ config(materialized='view', enabled=false) }}

WITH unified_visitor_data AS (
    SELECT DISTINCT
        CAST(dt AS DATE) AS report_date,
        visitor_id,
        CASE 
            WHEN psid_evar_id IS NULL THEN 
                CASE 
                    WHEN LENGTH(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1)) <= 8 
                    THEN CAST(SPLIT_PART(SPLIT_PART(url_parameters_evar_text, '&hctky=', 2), '&', 1) AS VARCHAR) 
                    ELSE '' 
                END
            ELSE CAST(psid_evar_id AS VARCHAR) 
        END AS unified_id,
        REPLACE(REPLACE(sitecore_evar_id, '}', ''), '{', '') AS sitecore_id,
        post_evar139 AS persistence_cid,
        visits
    FROM AUDIENCE_INSIGHTS_13867_UAT_DB.AIA_DATALAKE.WEB_HIT_DATA
    WHERE exclude_hit = 0
      AND dt >= '2025-06-15' AND CAST(dt AS date) <= DATEADD('day', -2, current_date)
      AND hit_source NOT IN (5, 7, 8, 9)
      AND LOWER(site_section_2_evar_name) <> 'alumni'
      AND LOWER(user_server) IN (
          'www.mckinsey.com', 
          'www.mckinsey.com.br', 
          'www.mckinsey.de', 
          'covid-tracker.mckinsey.com', 
          'www.mckinsey.org'
      )
      AND (
          post_evar88 NOT IN (
              'iPhone MckinseyInsightsApp', 
              'Android Mobile MckinseyInsightsApp', 
              'iPad MckinseyInsightsApp', 
              'MckinseyInsightsApp', 
              'Android MckinseyInsightsApp', 
              'amazon-kendra', 
              'amazon-QBusiness', 
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 
              'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 
              'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 
              'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 
              'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +)', 
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 
              'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +)'
          ) 
          OR post_evar88 IS NULL)
      AND sitecore_evar_id IN ( '9860F7BE-4E5A-4AA0-ACA2-D66D825313F7',   '7BE452E6-A637-49EC-9A3C-43C095622FB9',  '43B96A03-4692-474B-AB63-D67398686B28' ,'A3A91673-1B4B-4984-9C36-59FF45A59BA3')
)


, Web_overall as 
( SELECT DISTINCT report_date, sitecore_id, persistence_cid, visits ,visitor_id 
  FROM web_data )

-- User Identification Start
, user_subscriptions AS (
        SELECT
    distinct
    user_identifier,
    email_text
FROM user_subscription
)
,source_identification as (
select Distinct wh.visitor_id, cv.final_identifier, cv.identifier_source
from web_data wh
inner join AUDIENCE_INSIGHTS_13867_UAT_DB.AIA_DATALAKE.transit_psid_hctky_fmno_evar86 cv on wh.visitor_id = cv.visitor_id
)
,user_identifier_and_hctky_email_address as (
    select Distinct si.visitor_id,si.final_identifier,us.email_text email_text 
    from source_identification si 
    inner join user_subscriptions us on si.final_identifier = cast(us.user_identifier as VARCHAR) 
           AND si.identifier_source IN ('user_identifier', 'user_identifier_hctky')
)
,fmno_email_address as (
    select Distinct si.visitor_id,si.final_identifier,al.primary_email email_text
    from source_identification si
    inner join ALUMNI_CENTER3_10037_UAT_DB.ALUMNI_DB.USER_CL_MV_AC3 al 
            on si.final_identifier = CAST(al.fmno AS VARCHAR) and identifier_source in ('fmno')
)
,cl4p_cl4c_email_address as (
    select Distinct si.visitor_id,si.final_identifier,oc.email_address_text email_text
    from source_identification si
    INNER join AUDIENCE_INSIGHTS_13867_UAT_DB.AIA_DATALAKE.ORGANIZATION_CONTACT oc
            on si.final_identifier = oc.contact_identifier 
            and identifier_source in ('cl4p_cl4c')
)
,combined_email_address as (
    SELECT Distinct visitor_id, email_text
    FROM user_identifier_and_hctky_email_address
    where email_text <> ''
    UNION ALL
    SELECT Distinct visitor_id, email_text
    FROM fmno_email_address
    where email_text <> ''
    UNION ALL
    SELECT Distinct visitor_id, email_text
    FROM cl4p_cl4c_email_address
    where email_text <> ''
)

-- User Identification End

-- CLIent Link Identification Start
,CL_overlap as (
    Select Distinct ca.*, 
    oc.contact_identifier,
    oc.first_name as CLFirstName,
    oc.last_name as CLLastName,
    oc.email_address_text,
    oa.organization_name,
    oc.contact_job_level_standardize_name,
    oa.client_opportunity_map_indicator,
     case when (oa.revenue like ('%00.%%') or oa.revenue like ('$00%%')) then 'less 1 bn' 
       when oa.revenue = '' then 'Blank' else 'more 1 bn' end as rev_cat
    FROM
     ((combined_email_address ca
      INNER JOIN AUDIENCE_INSIGHTS_13867_UAT_DB.AIA_DATALAKE.ORGANIZATION_CONTACT oc ON  (lower(oc.email_address_text) = lower(ca.email_text)))
      INNER JOIN AUDIENCE_INSIGHTS_13867_UAT_DB.AIA_DATALAKE.ORGANIZATION_ACCOUNT oa ON (oa.organization_identifier = oc.organization_identifier))
      WHERE 
        (NOT (oa.organization_identifier IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0'))) 
        AND (oc.contact_record_type_name = 'Public Contact') 
        AND (oc.delete_indicator_text = 'false') 
        AND (oa.delete_indicator_text = false) 
        AND (NOT (LOWER(oc.email_address_text) LIKE '%mckinsey.com%'))
        AND ca.email_text <> ''
)
, With_Com as (
Select A.* 
   , rs.email_address as rscr_email
   , rs.job_level
   , rs.highest_interaction_l6m,
    B.visitor_id as Identify_Visitors, 
    C.visitor_id as Client_Contact_VisitorId,
    C.contact_identifier,
    C.CLFirstName,
    C.CLLastName,
    C.email_address_text,
    C.organization_name,
    C.contact_job_level_standardize_name,
    C.client_opportunity_map_indicator,
    C.rev_cat,
CASE (rs.highest_interaction_l6m) 
WHEN 'R0' THEN 'R0 No contact with the executive in L6M (ClientLink)'
WHEN 'R1a' THEN 'R1 Contacted via email (Marketo, Smartshare, Outlook, Epsilon)'
WHEN 'R1b' THEN 'R1 Contacted via email (Marketo, Smartshare, Outlook, Epsilon)'
WHEN 'R1c' THEN 'R1 Contacted via email (Marketo, Smartshare, Outlook, Epsilon)'
WHEN 'R2a' THEN 'R2 Engagement on firm content (Marketo, ClientLink, Outlook)'
WHEN 'R2b' THEN 'R2 Engagement on firm content (Marketo, ClientLink, Outlook)'
WHEN 'R2c' THEN 'R2 Engagement on firm content (Marketo, ClientLink, Outlook)'
WHEN 'R2d' THEN 'R2 Engagement on firm content (Marketo, ClientLink, Outlook)'
WHEN 'R3a' THEN 'R3 Active dialogue'
WHEN 'R3b' THEN 'R3 Active dialogue'
WHEN 'R5a' THEN 'R5 Sponsoring projects (Organization level)'
WHEN 'R5b' THEN 'R5 Sponsoring projects (Organization level)'
END as RScore
from Web_overall AS A
left join (Select distinct visitor_id from combined_email_address) as B on A.visitor_id = B.visitor_id 
left join CL_overlap as C
       on A.visitor_id = C.visitor_id
 LEFT JOIN 
 AUDIENCE_INSIGHTS_13867_UAT_DB.AIA_DATALAKE.WEB_VISITOR_ALL_PSID_RSCORE_VW as rs 
 ON rs.visitor_id = A.visitor_id      
       )
Select * , 
 Case when client_opportunity_map_indicator = 1 then visitor_id end as Client_COM_Visitors,
 Case when client_opportunity_map_indicator = 1 then email_address_text end as Client_COM_Email,
 Case when client_opportunity_map_indicator = 1 then organization_name end as Client_Contact_COM_Org,
 (Case when (
           contact_job_level_standardize_name LIKE '%Board%' OR
           contact_job_level_standardize_name LIKE '%Chief Executive Officer%' OR
           contact_job_level_standardize_name LIKE '%C-Suite%' OR
           contact_job_level_standardize_name LIKE '%President/Head/SVP/EVP%') 
 and client_opportunity_map_indicator = 1 then visitor_id end ) as Executive_COM_Contact_Visitors ,
 Case when (
           contact_job_level_standardize_name LIKE '%Board%' OR
           contact_job_level_standardize_name LIKE '%Chief Executive Officer%' OR
           contact_job_level_standardize_name LIKE '%C-Suite%' OR
           contact_job_level_standardize_name LIKE '%President/Head/SVP/EVP%') then visitor_id end as Executive_Client_Contact_Visitors ,
 (Case when (
           contact_job_level_standardize_name LIKE '%Board%' OR
           contact_job_level_standardize_name LIKE '%Chief Executive Officer%' OR
           contact_job_level_standardize_name LIKE '%C-Suite%' OR
           contact_job_level_standardize_name LIKE '%President/Head/SVP/EVP%') 
 and client_opportunity_map_indicator = 1 then email_address_text end ) as Executive_COM_Contact_Email,
 (Case when (
   contact_job_level_standardize_name LIKE '%Board%' OR
   contact_job_level_standardize_name LIKE '%Chief Executive Officer%' OR
   contact_job_level_standardize_name LIKE '%C-Suite%' OR
   contact_job_level_standardize_name LIKE '%President/Head/SVP/EVP%') then email_address_text end ) as Executive_Client_Contact_Email,
 Case when client_opportunity_map_indicator = 1 then organization_name end as Overall_COM_Org,
 Case when rev_cat = 'more 1 bn' then visitor_id end as More_than_1Bn_Visitors,
 Case when rev_cat = 'more 1 bn' then email_address_text end as More_than_1Bn_Email,
 Case when rev_cat = 'more 1 bn' then organization_name end as More_than_1Bn_Org
from With_Com
