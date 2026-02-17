{{ config(materialized='view') }}

-- Ring Central event data sources not available in UAT environment
-- Creating stub view for compatibility
SELECT 
    CAST(NULL AS VARCHAR) AS event_id,
    CAST(NULL AS VARCHAR) AS event_name,
    CAST(NULL AS DATE) AS event_date,
    CAST(NULL AS VARCHAR) AS registration_id
WHERE 1 = 0
