{{ config(materialized='view') }}

WITH open_date AS (
    SELECT
      customer_key_identifier,
      MAX(action_timestamp) AS last_open_date
    FROM email_activity_data
    WHERE
      action_type_name = 'Open'
      AND subject_line_text NOT LIKE '%[#assign%'
      AND LOWER(tag_m_text) NOT LIKE '%n48%'
      AND action_event_date BETWEEN '2023-01-01' AND TO_VARCHAR(DATEADD(day, 8, DATE_TRUNC('month', CURRENT_DATE)))
    GROUP BY customer_key_identifier
  ),
  click_date AS (
    SELECT
      customer_key_identifier,
      MAX(action_timestamp) AS last_click_date
    FROM email_activity_data
    WHERE
      action_type_name = 'Click'
      AND LOWER(tag_m_text) NOT LIKE '%n48%'
      AND action_event_date BETWEEN '2023-01-01' AND TO_VARCHAR(DATEADD(day, 8, DATE_TRUNC('month', CURRENT_DATE)))
    GROUP BY customer_key_identifier
  ),
  active AS (
    SELECT
      a.email_address_text,
      a.join_date,
      CASE WHEN (
        (
          LEFT(o.last_open_date, 10) > TO_VARCHAR(DATEADD(day, -365, DATEADD(day, -1, DATE_TRUNC('month', CURRENT_DATE))))
          OR LEFT(c.last_click_date, 10) > TO_VARCHAR(DATEADD(day, -365, DATEADD(day, -1, DATE_TRUNC('month', CURRENT_DATE))))
          OR LEFT(a.date_last_visit_date, 10) > TO_VARCHAR(DATEADD(day, -180, DATEADD(day, -1, DATE_TRUNC('month', CURRENT_DATE))))
          OR (
            LEFT(a.join_date, 10) > TO_VARCHAR(DATEADD(day, -365, DATEADD(day, -1, DATE_TRUNC('month', CURRENT_DATE))))
            AND LEFT(a.join_date, 10) >= '2022-04-02'
          )
        )
        AND LEFT(a.join_date, 10) <= TO_VARCHAR(DATEADD(day, -1, DATE_TRUNC('month', CURRENT_DATE)))
        AND a.email_address_delivery_status = 'G'
        AND (a.email_channel_opt_out_flag_indicator = 'N' OR a.email_channel_opt_out_flag_indicator = '')
        AND (
          a.n01_indicator = 'Y' OR a.n02_indicator = 'Y' OR a.n03_indicator = 'Y' OR a.n04_indicator = 'Y' OR a.n05_indicator = 'Y'
          OR a.n06_indicator = 'Y' OR a.n07_indicator = 'Y' OR a.n08_indicator = 'Y' OR a.n09_indicator = 'Y' OR a.n10_indicator = 'Y'
          OR a.n11_indicator = 'Y' OR a.n12_indicator = 'Y' OR a.n13_indicator = 'Y' OR a.n14_indicator = 'Y' OR a.n15_indicator = 'Y'
          OR a.n16_indicator = 'Y' OR a.n17_indicator = 'Y' OR a.n18_indicator = 'Y' OR a.n19_indicator = 'Y' OR a.n20_indicator = 'Y'
          OR a.n21_indicator = 'Y' OR a.n22_indicator = 'Y' OR a.n23_indicator = 'Y' OR a.n24_indicator = 'Y' OR a.n25_indicator = 'Y'
          OR a.n26_indicator = 'Y' OR a.n27_indicator = 'Y' OR a.n28_indicator = 'Y' OR a.n29_indicator = 'Y' OR a.n30_indicator = 'Y'
          OR a.n31_indicator = 'Y' OR a.n32_indicator = 'Y' OR a.n33_indicator = 'Y' OR a.n34_indicator = 'Y' OR a.n35_indicator = 'Y'
          OR a.n36_indicator = 'Y' OR a.n37_indicator = 'Y' OR a.n38_indicator = 'Y' OR a.n39_indicator = 'Y' OR a.n40_indicator = 'Y'
          OR a.n41_indicator = 'Y' OR a.n42_indicator = 'Y' OR a.n43_indicator = 'Y' OR a.n44_indicator = 'Y' OR a.n45_indicator = 'Y'
          OR a.n46_indicator = 'Y' OR a.n47_indicator = 'Y' OR a.n49_indicator = 'Y' OR a.n50_indicator = 'Y' OR a.n51_indicator = 'Y'
          OR a.n52_indicator = 'Y' OR a.n53_indicator = 'Y' OR a.n54_indicator = 'Y' OR a.n55_indicator = 'Y' OR a.n56_indicator = 'Y'
          OR a.n57_indicator = 'Y' OR a.n58_indicator = 'Y' OR a.n59_indicator = 'Y' OR a.n60_indicator = 'Y' OR a.n61_indicator = 'Y'
          OR a.n62_indicator = 'Y' OR a.n63_indicator = 'Y' OR a.n64_indicator = 'Y'
        )
      )
      THEN 1 ELSE 0 END AS active_flag
    FROM AIA_DATALAKE.CUSTOMER_PROFILE_DATA a
    LEFT JOIN click_date c ON a.customer_key_identifier = c.customer_key_identifier
    LEFT JOIN open_date o ON a.customer_key_identifier = o.customer_key_identifier
    WHERE a.file_date = (
      SELECT CASE
        WHEN EXISTS (
          SELECT 1
          FROM AIA_DATALAKE.CUSTOMER_PROFILE_DATA cp
          WHERE cp.file_date = TO_CHAR(DATEADD(day, 1, DATE_TRUNC('month', CURRENT_DATE)), 'YYYYMMDD')
        ) THEN TO_CHAR(DATEADD(day, 1, DATE_TRUNC('month', CURRENT_DATE)), 'YYYYMMDD')
        ELSE MAX(cp.file_date)
      END
      FROM AIA_DATALAKE.CUSTOMER_PROFILE_DATA cp
    )
      AND a.customer_key_identifier IS NOT NULL
  ),
  active_new AS (
    SELECT DISTINCT LOWER(TRIM(email_address_text)) AS active_new
    FROM active
    WHERE active_flag = 1
      AND LEFT(join_date, 10) BETWEEN TO_VARCHAR(DATEADD(month, -1, DATE_TRUNC('month', CURRENT_DATE)))
        AND TO_VARCHAR(DATEADD(day, -1, DATE_TRUNC('month', CURRENT_DATE)))
  ),
  active_total AS (
    SELECT DISTINCT LOWER(TRIM(email_address_text)) AS active_total
    FROM active
    WHERE active_flag = 1
  )
SELECT active_email_ids
FROM (
  SELECT DISTINCT at.active_total AS active_email_ids
  FROM active_total at
  LEFT JOIN active_new an ON at.active_total = an.active_new
)
