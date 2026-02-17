{{ config(materialized='view') }}

-- This view references CD_ANALYTICS.CA_PROD.RPTNG_SEGMENTATION which is not available in UAT
-- Creating a stub view with expected columns based on usage patterns
SELECT 
    CAST(NULL AS VARCHAR) AS contact_id,
    CAST(NULL AS VARCHAR) AS organization_identifier,
    CAST(NULL AS VARCHAR) AS contact_identifier,
    CAST(NULL AS VARCHAR) AS r_score,
    CAST(NULL AS VARCHAR) AS interaction_level,
    CAST(NULL AS VARCHAR) AS job_title,
    CAST(NULL AS VARCHAR) AS highest_interaction_l6m,
    CAST(NULL AS VARCHAR) AS email_address,
    CAST(NULL AS VARCHAR) AS job_level,
    CAST(NULL AS VARCHAR) AS organization_name,
    CAST(NULL AS VARCHAR) AS com_tagged,
    CAST(NULL AS VARCHAR) AS COM_INDUSTRY,
    CAST(NULL AS VARCHAR) AS full_name,
    CAST(NULL AS VARCHAR) AS interaction_path,
    CAST(NULL AS VARCHAR) AS email_bounce_indicator_l30d,
    CAST(NULL AS VARCHAR) AS job_function,
    CAST(NULL AS VARCHAR) AS region,
    CAST(NULL AS VARCHAR) AS dotcom_flag,
    CAST(NULL AS VARCHAR) AS alumni_flag
WHERE 1 = 0
