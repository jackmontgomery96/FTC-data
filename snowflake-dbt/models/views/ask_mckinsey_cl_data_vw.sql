{{ config(materialized='view') }}

WITH ask_mckc_cte AS (
    SELECT DISTINCT
    TRY_CAST(USER_ID AS NUMBER) AS ID
    FROM {{ ref('ask_mckinsey_user_id_vw') }}
    where TRY_CAST(USER_ID AS NUMBER) is not null and cast(timestamp as date) >= '2025-07-01'
),
email_ids_from_us AS (
    SELECT 
        us.email_text, 
        ask.id
    FROM {{ ref('user_subscription') }} us
    INNER JOIN ask_mckc_cte ask
        ON us.user_identifier = ask.id
),
clientlink_ranked AS (
    SELECT 
        *,
        ROW_NUMBER() OVER (
            PARTITION BY email_address_text 
            ORDER BY last_modify_date DESC
        ) AS row_num
    FROM {{ ref('clientlink_data_360_vw') }}
),
overall_CL_overlap as (SELECT DISTINCT
    em.id,
    cl.email_address_text AS clientlink_email_id,
    cl.first_name,
    cl.last_name,
    cl.contact_job_level_standardize_name,
    cl.organization_name,
    cl.latest_interaction
FROM clientlink_ranked cl
INNER JOIN email_ids_from_us em
    ON cl.email_address_text = em.email_text
WHERE cl.row_num = 1
),
overall_CL_COM_overlap as (SELECT DISTINCT
    em.id,
    cl.email_address_text AS clientlink_email_id,
    cl.first_name,
    cl.last_name,
    cl.contact_job_level_standardize_name,
    cl.organization_name,
    cl.latest_interaction
FROM clientlink_ranked cl
INNER JOIN email_ids_from_us em
    ON cl.email_address_text = em.email_text
WHERE cl.row_num = 1 
    AND cl.client_opportunity_map_indicator = 1
),
cxo_data as (
SELECT DISTINCT
    em.id,
    cl.email_address_text AS clientlink_email_id,
    cl.first_name,
    cl.last_name,
    cl.contact_job_level_standardize_name,
    cl.organization_name,
    cl.latest_interaction
FROM clientlink_ranked cl
INNER JOIN email_ids_from_us em
    ON cl.email_address_text = em.email_text
WHERE cl.row_num = 1 
    AND cl.client_opportunity_map_indicator = 1 
    AND (
        contact_job_level_standardize_name LIKE '%Board%' 
        OR contact_job_level_standardize_name LIKE '%Chief Executive Officer%' 
        OR contact_job_level_standardize_name LIKE '%C-Suite%' 
        OR contact_job_level_standardize_name LIKE '%President/Head/SVP/EVP%'
    )
)
SELECT 
    'OVERALL_CL_OVERLAP' AS KPI_TYPE,
    COUNT(distinct clientlink_email_id) AS CL_OVERLAP_COUNT
FROM overall_CL_overlap
UNION ALL
SELECT 
    'OVERALL_CL_COM_OVERLAP' AS KPI_TYPE,
    COUNT(distinct clientlink_email_id) AS CL_COM_OVERLAP_COUNT
FROM overall_CL_COM_overlap
UNION ALL
SELECT 
    'CL_COM_CXO_LEVEL_USER' AS KPI_TYPE,
    COUNT(distinct clientlink_email_id) AS CL_COM_CXO_OVERLAP_COUNT
FROM cxo_data
