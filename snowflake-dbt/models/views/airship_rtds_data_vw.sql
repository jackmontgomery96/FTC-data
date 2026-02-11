{{ config(materialized='view') }}

WITH push_body_titles AS (
    SELECT
      group_id,
      push_id,
      custom_title
    FROM airship_rtds_events_data
    WHERE type = 'PUSH_BODY' AND custom_title <> ''
),
  send_with_updated_title AS (
    SELECT
      s.*,
      COALESCE(NULLIF(TRIM(s.custom_title), ''), p_by_group.custom_title, p_by_push.custom_title) AS updated_custom_title
    FROM airship_rtds_events_data s
      LEFT JOIN push_body_titles p_by_group ON s.group_id IS NOT NULL AND s.group_id = p_by_group.group_id
      LEFT JOIN push_body_titles p_by_push ON s.push_id IS NOT NULL AND s.push_id = p_by_push.push_id
    WHERE s.type = 'SEND'
  ),
  open_with_updated_title AS (
    SELECT
      s.*,
      COALESCE(
        NULLIF(TRIM(s.custom_title), ''),
        c_by_group.custom_title,
        c_by_push.custom_title,
        c_by_last_group.custom_title,
        c_by_last_push.custom_title
      ) AS updated_custom_title
    FROM airship_rtds_events_data s
      LEFT JOIN push_body_titles c_by_group ON s.triggering_group_id IS NOT NULL AND s.triggering_group_id = c_by_group.group_id
      LEFT JOIN push_body_titles c_by_push ON s.triggering_push_id IS NOT NULL AND s.triggering_push_id = c_by_push.push_id
      LEFT JOIN push_body_titles c_by_last_group ON s.last_delivered_group_id IS NOT NULL AND s.last_delivered_group_id = c_by_last_group.group_id
      LEFT JOIN push_body_titles c_by_last_push ON s.last_delivered_push_id IS NOT NULL AND s.last_delivered_push_id = c_by_last_push.push_id
    WHERE s.type = 'OPEN'
  ),
  other_rows AS (
    SELECT *,
      custom_title AS updated_custom_title
    FROM airship_rtds_events_data
    WHERE type NOT IN ('SEND', 'OPEN')
  ),
  indirect_open_events AS (
    SELECT *
    FROM open_with_updated_title
    WHERE (
      (triggering_push_id IS NULL OR TRIM(triggering_push_id) = '')
      AND (triggering_group_id IS NULL OR TRIM(triggering_group_id) = '')
      AND (
        (last_delivered_push_id IS NOT NULL AND TRIM(last_delivered_push_id) <> '')
        OR (last_delivered_group_id IS NOT NULL AND TRIM(last_delivered_group_id) <> '')
      )
    )
  ),
  indirect_open_send_matches AS (
    SELECT
      o.id,
      o.type,
      o.occurred,
      o.processed,
      o.device_type,
      o.channel,
      o.named_user_id,
      o.push_id,
      o.group_id,
      o.alerting,
      o.triggering_push_id,
      o.triggering_group_id,
      o.last_delivered_push_id,
      o.last_delivered_group_id,
      o.session_id,
      s.custom_title,
      o.occurred_date,
      s.updated_custom_title,
      TRUE AS is_indirect_open_match
    FROM send_with_updated_title s
      INNER JOIN indirect_open_events o
        ON s.channel = o.channel
        -- AND TO_TIMESTAMP(s.occurred, 'YYYY-MM-DD\"T\"HH24:MI:SS.FF3\"Z\"')
        --   BETWEEN (
        --     TO_TIMESTAMP(o.occurred, 'YYYY-MM-DD\"T\"HH24:MI:SS.FF3\"Z\"') - INTERVAL '12' HOUR
        --   ) AND TO_TIMESTAMP(o.occurred, 'YYYY-MM-DD\"T\"HH24:MI:SS.FF3\"Z\"')
        AND TO_TIMESTAMP(s.occurred, 'YYYY-MM-DD\"T\"HH24:MI:SS.FF3\"Z\"')
    BETWEEN DATEADD(hour, -12, TO_TIMESTAMP(o.occurred, 'YYYY-MM-DD\"T\"HH24:MI:SS.FF3\"Z\"'))
    AND TO_TIMESTAMP(o.occurred, 'YYYY-MM-DD\"T\"HH24:MI:SS.FF3\"Z\"')
  )
SELECT
  CASE
    WHEN is_indirect_open_match THEN 'INDIRECT_OPEN'
    WHEN type = 'OPEN' AND (
      (triggering_push_id IS NOT NULL AND TRIM(triggering_push_id) <> '')
      OR (triggering_group_id IS NOT NULL AND TRIM(triggering_group_id) <> '')
    ) THEN 'DIRECT_OPEN'
    WHEN type = 'OPEN' AND (
      (triggering_push_id IS NULL OR TRIM(triggering_push_id) = '')
      AND (triggering_group_id IS NULL OR TRIM(triggering_group_id) = '')
      AND (
        (last_delivered_push_id IS NOT NULL AND TRIM(last_delivered_push_id) <> '')
        OR (last_delivered_group_id IS NOT NULL AND TRIM(last_delivered_group_id) <> '')
      )
    ) THEN 'INDIRECT_OPEN_BASE'
    ELSE type
  END AS detailed_event_type,
  type AS event_type,
  occurred AS occurred_time,
  processed AS processed_time,
  occurred_date,
  TO_DATE(TO_TIMESTAMP(processed, 'YYYY-MM-DD\"T\"HH24:MI:SS.FF3\"Z\"')) AS processed_date,
  device_type,
  channel,
  named_user_id AS PSID,
  push_id,
  group_id,
  alerting,
  triggering_push_id,
  triggering_group_id,
  last_delivered_push_id,
  last_delivered_group_id,
  session_id,
  updated_custom_title AS Message
FROM (
  SELECT *, FALSE AS is_indirect_open_match FROM send_with_updated_title
  UNION ALL
  SELECT *, FALSE AS is_indirect_open_match FROM open_with_updated_title
  UNION ALL
  SELECT *, FALSE AS is_indirect_open_match FROM other_rows
  UNION ALL
  SELECT * FROM indirect_open_send_matches
) final_result
