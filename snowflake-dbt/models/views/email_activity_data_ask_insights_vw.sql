{{ config(materialized='view') }}

WITH filtered_email AS (
    SELECT
        *
    FROM email_activity_data
    WHERE action_event_date >= '2024-01-01'
      AND action_type_name <> 'botopen'
      AND subject_line_text NOT LIKE '%[#assign%'
      AND (
            link_name IS NULL
            OR link_name = ''
            OR link_name NOT LIKE '%ghost_%'
          )
),
campagin_mapping AS (
    SELECT
        e.*,
        m.campaign_identifier AS campaign_id,
        m.email_sub_category,
        m.email_category
    FROM filtered_email e
    LEFT JOIN {{ ref('emd_message_to_campaign_mapping_vw') }} m
        ON e.deployment_identifier = m.deployment_identifier
),
email_daily_scorecard AS (
    SELECT
        ea.*,
        ei.email_send_date
    FROM campagin_mapping ea
    INNER JOIN (
        SELECT *
        FROM email_info
        WHERE rtm_flag = 0
    ) ei
        ON ea.message_name = ei.message_name
       AND ea.deployment_identifier = ei.deployment_identifier
    WHERE
        NOT (ei.tag_m_text LIKE '%n48%')
        AND ei.tag_m_text <> ''
        AND ei.tag_m_text <> 'n01;promo'
        AND ei.tag_m_text <> 'n32;rethink'
        AND NOT (ei.subject_line_text LIKE '%[#assign%')
)
SELECT
    e.*,
    ct.global_reads,
    ct.insight_reads,
    ct.com_reads
FROM emd_campaign_traffic_data_vw ct
LEFT JOIN email_daily_scorecard e
    ON e.deployment_identifier = ct.DEPLOYMENT_ID_EPSILON_EVAR_ID
   AND e.email_send_date = ct.dt
