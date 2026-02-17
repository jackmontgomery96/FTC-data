{{ config(materialized='view') }}

SELECT
    visitor_id,
    user_identifier,
    COALESCE(email_address,'') AS email_address,
    COALESCE(job_level,'') AS job_level,
    COALESCE(highest_interaction_l6m,'') AS highest_interaction_l6m
FROM (
    SELECT
        vp.visitor_id,
        vp.user_identifier,
        us.email_text AS email_address,
        oc.contact_job_level_standardize_name AS job_level,
        rs.highest_interaction_l6m,
        ROW_NUMBER() OVER (
            PARTITION BY vp.visitor_id
            ORDER BY 
                rs.highest_interaction_l6m DESC,
                us.email_text ASC,
                oc.contact_job_level_standardize_name ASC
        ) AS rn
    FROM
        transit_adobe_web_visitor_psid_360 vp
        LEFT JOIN user_subscription us ON vp.user_identifier = CAST(us.user_identifier AS VARCHAR)
        INNER JOIN organization_contact oc
            ON us.email_text = oc.email_address_text
           AND oc.contact_record_type_name = 'Public Contact'
        INNER JOIN {{ ref('crm_level_of_interaction_r_score') }} rs
            ON LOWER(us.email_text) = LOWER(rs.email_address)
    WHERE
        length(vp.user_identifier) > 5
        AND oc.email_address_text IS NOT NULL AND oc.email_address_text <> ''
        AND rs.email_address IS NOT NULL AND rs.email_address <> ''
) sub
WHERE rn = 1
