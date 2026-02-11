{{ config(materialized='view') }}

WITH events_cl_data AS (
  SELECT
    rsvp_date,
        '' AS parent_contact_id,
        firstname AS attendee_first_name,
        lastname AS attendee_last_name,
        title AS event_attendee_job_title,
        '' AS job_level_standardized,
        company,
        email AS attendee_email_address,
        status AS event_status,
        TRY_TO_TIMESTAMP_NTZ(timestart) AS event_start_date,
        TRY_TO_TIMESTAMP_NTZ(timeend) AS event_end_date,
        name AS event_name,
        '' AS region_original,
        '' AS region_standardized,
        country,
        '' AS event_format_original,
        '' AS event_format_standardized,
        '' AS event_organizer,
        eventid AS event_id
      FROM ring_central_events_data_vw
  ),

  campaign_data AS (
    SELECT *
    FROM (
      SELECT
        cm.campaign_member_identifier,
        cm.status_name,
        cm.campaign_member_name,
        cm.etl_load_timestamp AS cm_etl_load_timestamp,
        cm.cvent_status_text,
        cm.cvent_event_identifier,
        cm.cvent_invitee_identifier,
        c.standard_campaign_name,
        c.campaign_sub_type_name,
        c.campaign_type_name,
        c.campaign_status_name,
        c.campaign_start_date,
        c.campaign_end_date,
        c.etl_load_timestamp AS c_etl_load_timestamp,
        c.tracking_only,
        ROW_NUMBER() OVER (
          PARTITION BY cm.campaign_member_identifier, cm.campaign_identifier
          ORDER BY cm.etl_load_timestamp DESC
        ) AS row_num
      FROM campaign_member cm
      INNER JOIN campaign c
        ON cm.campaign_identifier = c.campaign_identifier
      WHERE c.delete_indicator = 0
    )
    WHERE row_num = 1
  )

SELECT DISTINCT
  ev.*,
  oc.email_address_text,
  oc.contact_job_level_standardize_name,
  oa.client_opportunity_map_indicator,
  oa.organization_identifier AS CLorgidentifier,
  cd.*
FROM events_cl_data ev
INNER JOIN ORGANIZATION_CONTACT oc
  ON ev.attendee_email_address = oc.email_address_text
INNER JOIN organization_account oa
  ON oa.organization_identifier = oc.organization_identifier
LEFT JOIN campaign_data cd
  ON ev.event_id = cd.campaign_member_identifier
WHERE
  ev.attendee_email_address <> ''
  AND oa.organization_identifier NOT IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0')
  AND oc.contact_record_type_name = 'Public Contact'
  AND oc.delete_indicator_text = 'false'
  AND oa.delete_indicator_text = false
  AND LOWER(oc.email_address_text) NOT LIKE '%mckinsey.com%'
