{{ config(materialized='view', enabled=false) }}

WITH web_hit_data_cte AS (
    SELECT 
        sitecore_evar_id, 
        visitor_id, 
        visits, 
        post_page_event, 
        url, 
        psid_evar_id, 
        hit_source, 
        user_server,
        post_evar88, 
        site_section_2_evar_name, 
        last_touch_marketing_channel_name, 
        campaign_id_evar_text, 
        report_suite_time,
        url_parameters_evar_text, 
        evar41, 
        dt
    FROM web_hit_data
    WHERE dt = TO_VARCHAR(CURRENT_DATE() - 1)
),
app_hit_data_cte AS (
    SELECT
        REGEXP_REPLACE(REGEXP_REPLACE(sitecore_evar_id, '\\{', ''), '\\}', '') AS sitecore_evar_id,
        visitor_id,
        post_page_event,
        ps_prop_id,
        last_touch_channel_name,
        post_campaign_tracking_code,
        exclude_hit,
        hit_source,
        screen_name_evar_text,
        dt
    FROM app_hit_data
    WHERE dt = TO_VARCHAR(CURRENT_DATE() - 1)
),
persistence_cid_summary_cte AS (
    SELECT 
       sitecore_evar_id,
       post_evar139,
       visitor_id,
       visits,
       report_suite_time
    FROM ARTICLE_PRACTICE_SUMMARY
    WHERE post_evar139 != '' AND dt = TO_VARCHAR(CURRENT_DATE() - 1)
),
alumni_data_cte AS (
    SELECT 
        fmno,
        primary_email,
        employment_status,
        deceased_date,
        site_access
    FROM ALUMNI_CENTER3_10037_UAT_DB.ALUMNI_DB.USER_DATA_MV_AC3
    WHERE employment_status = 'Alumni'
      AND deceased_date IS NULL
      AND site_access = 1
),
web_fmno_data_cte AS (
    SELECT DISTINCT
        visitor_id, 
        evar41, 
        dt
    FROM web_hit_data_cte
    WHERE evar41 != ''
),
AdobeWebData AS (
    SELECT DISTINCT
        'mckinsey_dot_com' AS source,
        web_data.sitecore_evar_id,
        web_data.visitor_id,
        post_page_event,
        url,
        CAST(psid_data.user_identifier AS STRING) AS psid,
        last_touch_marketing_channel_name AS last_touch_channel,
        CASE 
            WHEN post_evar139 IS NOT NULL AND post_evar139 <> '' THEN post_evar139
            WHEN campaign_id_evar_text IS NOT NULL AND campaign_id_evar_text <> '' THEN campaign_id_evar_text
            WHEN web_data.url_parameters_evar_text LIKE '%cid=%' THEN REGEXP_SUBSTR(web_data.url_parameters_evar_text, 'cid=([^&]+)', 1, 1, 'e', 1)
            ELSE NULL
        END AS persistence_cid,
        web_data.dt
    FROM web_hit_data_cte web_data
    LEFT JOIN TRANSIT_ADOBE_WEB_VISITOR_PSID_360 psid_data ON web_data.visitor_id = psid_data.visitor_id
    LEFT JOIN persistence_cid_summary_cte persit_CID ON web_data.sitecore_evar_id = persit_CID.sitecore_evar_id
        AND web_data.visitor_id = persit_CID.visitor_id
        AND web_data.visits = persit_CID.visits
        AND web_data.report_suite_time = persit_CID.report_suite_time
    WHERE hit_source NOT IN (5,7,8,9) 
      AND LOWER(user_server) IN ('www.mckinsey.com','www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com','www.mckinsey.org')
      AND post_evar88 NOT IN (
            'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
        )
      AND LOWER(TRIM(site_section_2_evar_name)) NOT IN ('alumni')
),
AdobeAppData AS (
    SELECT DISTINCT
        'insights_app' AS source,
        CASE
             WHEN app.screen_name_evar_text = screen.screen_name THEN screen.random_sid_id
             ELSE app.sitecore_evar_id
        END AS sitecore_evar_id,
        app.visitor_id,
        app.post_page_event,
        '' AS url,
        CAST(app.ps_prop_id AS STRING) AS psid,
        app.last_touch_channel_name AS last_touch_channel,
        app.post_campaign_tracking_code AS persistence_cid,
        app.dt
    FROM app_hit_data_cte app
    LEFT JOIN APP_SCREEN_NAME_MAPPING screen ON app.screen_name_evar_text = screen.screen_name
    WHERE exclude_hit = 0 AND hit_source NOT IN (5, 7, 8, 9)
),
AlumniWebData AS (
    SELECT DISTINCT
        'mckinsey_dot_com_alumni' AS source,
        web_data.sitecore_evar_id,
        web_data.visitor_id,
        post_page_event,
        url,
        CAST(psid_data.user_identifier AS STRING) AS psid,
        last_touch_marketing_channel_name AS last_touch_channel,
        CASE 
            WHEN post_evar139 IS NOT NULL AND post_evar139 <> '' THEN post_evar139
            WHEN campaign_id_evar_text IS NOT NULL AND campaign_id_evar_text <> '' THEN campaign_id_evar_text
            WHEN web_data.url_parameters_evar_text LIKE '%cid=%' THEN REGEXP_SUBSTR(web_data.url_parameters_evar_text, 'cid=([^&]+)', 1, 1, 'e', 1)
            ELSE NULL
        END AS persistence_cid,
        web_data.dt
    FROM web_hit_data_cte web_data
    LEFT JOIN TRANSIT_ADOBE_WEB_VISITOR_PSID_360 psid_data ON web_data.visitor_id = psid_data.visitor_id
    LEFT JOIN persistence_cid_summary_cte persit_CID ON web_data.sitecore_evar_id = persit_CID.sitecore_evar_id
        AND web_data.visitor_id = persit_CID.visitor_id
        AND web_data.visits = persit_CID.visits
        AND web_data.report_suite_time = persit_CID.report_suite_time
    WHERE hit_source NOT IN (5,7,8,9) 
      AND LOWER(user_server) IN ('www.mckinsey.com','www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com','www.mckinsey.org')
      AND post_evar88 NOT IN (
            'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp', 'amazon-kendra', 'amazon-QBusiness', 
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36', 
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36', 
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36', 
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36', 
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)', 
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36', 
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36', 
            'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
        )
      AND LOWER(TRIM(site_section_2_evar_name)) = 'alumni'
),
union_app_web AS (
    SELECT
        source,
        sitecore_evar_id,
        visitor_id,
        post_page_event,
        url,
        psid,
        last_touch_channel,
        persistence_cid,
        dt
    FROM AdobeWebData
    UNION ALL
    SELECT
        source,
        sitecore_evar_id,
        visitor_id,
        post_page_event,
        url,
        psid,
        last_touch_channel,
        persistence_cid,
        dt
    FROM AdobeAppData
    UNION ALL
    SELECT
        source,
        sitecore_evar_id,
        visitor_id,
        post_page_event,
        url,
        psid,
        last_touch_channel,
        persistence_cid,
        dt
    FROM AlumniWebData
),
adobe_data AS (
    SELECT
        source,
        sitecore_evar_id,
        visitor_id,
        post_page_event,
        url,
        psid,
        last_touch_channel,
        persistence_cid,
        dt
    FROM union_app_web
    WHERE sitecore_evar_id <> 'EED3FBEE-6CC2-4C6B-94B1-61FA4FC83857'
),
user_subscriptions AS (
    SELECT DISTINCT 
        user_identifier,
        email_text
    FROM USER_SUBSCRIPTION
),
client_link AS (
    SELECT DISTINCT
        email_address_text
    FROM organization_contact
    WHERE email_address_text != ''
),
adobe_data_final_cte AS (
    SELECT DISTINCT
        adobe_data.source AS SOURCE_NAME,
        adobe_data.sitecore_evar_id AS SITECORE_ID,
        adobe_data.visitor_id AS VISITOR_ID,
        CASE WHEN adobe_data.post_page_event = 0 THEN 1 ELSE 0 END AS PAGE_VIEW,
        adobe_data.url AS URL,
        client_link.email_address_text AS CL_EMAIL_ADDRESS,
        adobe_data.last_touch_channel AS LAST_TOUCH_CHANNEL,
        adobe_data.persistence_cid AS PERSISTENCE_CID,
        adobe_data.dt AS DT
    FROM adobe_data
    INNER JOIN user_subscriptions ON adobe_data.psid = CAST(user_subscriptions.user_identifier AS STRING)
    INNER JOIN client_link ON user_subscriptions.email_text = client_link.email_address_text
    WHERE adobe_data.psid IS NOT NULL AND adobe_data.sitecore_evar_id != ''
),
alumni_adobe_data_cte AS (
    SELECT DISTINCT
        'Alumni' AS SOURCE_NAME,
        alum.sitecore_evar_id AS SITECORE_ID,
        alum.visitor_id AS VISITOR_ID,
        CASE WHEN alum.post_page_event = 0 THEN 1 ELSE 0 END AS PAGE_VIEW,
        alum.url AS URL,
        alumni_data.primary_email AS CL_EMAIL_ADDRESS,
        alum.last_touch_channel AS LAST_TOUCH_CHANNEL,
        alum.persistence_cid AS PERSISTENCE_CID,
        alum.dt AS DT
    FROM AlumniWebData alum
    INNER JOIN web_fmno_data_cte fmno_d ON alum.visitor_id = fmno_d.visitor_id
    INNER JOIN alumni_data_cte alumni_data ON fmno_d.evar41 = alumni_data.fmno
),
final_data_load AS (
    SELECT
        SOURCE_NAME,
        SITECORE_ID,
        VISITOR_ID,
        PAGE_VIEW,
        URL,
        CL_EMAIL_ADDRESS,
        LAST_TOUCH_CHANNEL,
        PERSISTENCE_CID,
        DT
    FROM adobe_data_final_cte
    UNION ALL
    SELECT
        SOURCE_NAME,
        SITECORE_ID,
        VISITOR_ID,
        PAGE_VIEW,
        URL,
        CL_EMAIL_ADDRESS,
        LAST_TOUCH_CHANNEL,
        PERSISTENCE_CID,
        DT
    FROM alumni_adobe_data_cte
)
SELECT 
    SOURCE_NAME,
    SITECORE_ID,
    VISITOR_ID,
    PAGE_VIEW,
    URL,
    CL_EMAIL_ADDRESS,
    LAST_TOUCH_CHANNEL,
    PERSISTENCE_CID,
    DT,
    TO_VARCHAR(CURRENT_DATE()) AS SF_LOAD_DATE
FROM final_data_load
