{{ config(materialized='view') }}

WITH
  events_cl_data AS (
    SELECT
      EA.attendee_id,
      EA.source,
      EA.rsvp_status AS rsvp_status_original,
      '' AS rsvp_status_standardized,
      EA.rsvp_date,
      EA.parent_contact_id,
      EA.attendee_first_name,
      EA.attendee_last_name,
      EA.job_title AS event_attendee_job_title,
      EA.job_level_standardized,
      EA.company,
      EA.attendee_email_address,
      E.event_status,
      E.event_start_date,
      E.event_end_date,
      E.event_name,
      E.region AS region_original,
      '' AS region_standardized,
      E.country,
      E.event_format AS event_format_original,
      '' AS event_format_standardized,
      E.event_organizer,
      E.event_id
    FROM {{ ref('event_attendee_unified') }} EA
    LEFT JOIN {{ ref('event_unified') }} E ON E.event_id = EA.event_id

    UNION ALL

    SELECT
      registration_id AS attendee_id,
      'McKinsey live' AS source,
      '' AS rsvp_status_original,
      '' AS rsvp_status_standardized,
      CAST(NULL AS TIMESTAMP_NTZ) AS rsvp_date,
      '' AS parent_contact_id,
      '' AS attendee_first_name,
      '' AS attendee_last_name,
      '' AS event_attendee_job_title,
      '' AS job_level_standardized,
      '' AS company,
      '' AS attendee_email_address,
      '' AS event_status,
      CAST(NULL AS TIMESTAMP_NTZ) AS event_start_date,
      CAST(NULL AS TIMESTAMP_NTZ) AS event_end_date,
      event_name,
      '' AS region_original,
      '' AS region_standardized,
      '' AS country,
      '' AS event_format_original,
      '' AS event_format_standardized,
      '' AS event_organizer,
      event_id
    FROM {{ ref('ring_central_events_data_vw') }}
  ),

  campaign_data AS (
    SELECT 
      CAST(NULL AS VARCHAR) AS campaign_member_identifier,
      CAST(NULL AS VARCHAR) AS status_name,
      CAST(NULL AS VARCHAR) AS campaign_member_name,
      CAST(NULL AS TIMESTAMP_NTZ) AS cm_etl_load_timestamp,
      CAST(NULL AS VARCHAR) AS cvent_status_text,
      CAST(NULL AS VARCHAR) AS cvent_event_identifier,
      CAST(NULL AS VARCHAR) AS cvent_invitee_identifier,
      CAST(NULL AS VARCHAR) AS standard_campaign_name,
      CAST(NULL AS VARCHAR) AS campaign_sub_type_name,
      CAST(NULL AS VARCHAR) AS campaign_type_name,
      CAST(NULL AS VARCHAR) AS campaign_status_name,
      CAST(NULL AS DATE) AS campaign_start_date,
      CAST(NULL AS DATE) AS campaign_end_date,
      CAST(NULL AS TIMESTAMP_NTZ) AS c_etl_load_timestamp,
      CAST(NULL AS VARCHAR) AS tracking_only,
      1 AS row_num
    WHERE 1 = 0
  )

SELECT DISTINCT
  ev.*,
  oc.email_address_text,
  oc.contact_job_level_standardize_name,
  oa.client_opportunity_map_indicator,
  oa.organization_identifier AS CLorgidentifier,
  cd.*
FROM events_cl_data ev
INNER JOIN {{ ref('organization_contact') }} oc
  ON ev.attendee_email_address = oc.email_address_text
INNER JOIN {{ ref('organization_account') }} oa
  ON oa.organization_identifier = oc.organization_identifier
LEFT JOIN campaign_data cd
  ON ev.attendee_id = cd.campaign_member_identifier
WHERE
  ev.attendee_email_address <> ''
  AND oa.organization_identifier NOT IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0')
  AND oc.contact_record_type_name = 'Public Contact'
  AND oc.delete_indicator_text = 'false'
  AND oa.delete_indicator_text = false
  AND LOWER(oc.email_address_text) NOT LIKE '%mckinsey.com%'
