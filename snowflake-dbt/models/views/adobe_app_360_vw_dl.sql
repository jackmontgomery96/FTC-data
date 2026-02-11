{{ config(materialized='view') }}

SELECT
    'APP' AS source,
    REPLACE(REPLACE(sitecore_evar_id, '{', ''), '}', '') AS sitecore_evar_id,
    visitor_id,
    visits,
    country_name,
    LAST_TOUCH_CHANNEL_NAME,
    post_page_event,
    campaign_id,
    campaign_name,
    '' as channel_name,
    report_suite_time,
    SHARE_TYPE_PROP_NAME,
    '' as demandbase_slot_1_evar_name,
    '' as demandbase_slot_2_evar_name,
    '' as user_company_size_evar_count,
    '' as user_job_title_evar_name,
    '' as url_non_parameters_evar_text,
    SHARE_ARTICLE_EVENT_INDICATOR,
    mcvid_evar_id,
    login_status_evar_name,
    PS_PROP_ID,
    '' as on_site_audio_play_event_indicator,
    '' as registration_start_event_indicator,
    '' as event71_event_indicator,
    '' as event74_event_indicator,
    device_type,
    '' as marketing_alias_name,
    '' as demandbase_identifier,
    '' as demandbase_country_name,
    '' as post_evar88,
    '' as evar139,
    dt
    
FROM APP_HIT_DATA
WHERE dt >= '2024-01-01'
