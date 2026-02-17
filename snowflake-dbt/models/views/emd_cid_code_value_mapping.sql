{{ config(materialized='view') }}

-- Stub view for EMD CID Code Value Mapping
-- This table contains mappings for CID codes used in EMD analysis
SELECT
    CAST(NULL AS NUMBER(38,0)) AS TYPE_NO,
    CAST(NULL AS VARCHAR(16777216)) AS TYPE_NAME,
    CAST(NULL AS VARCHAR(16777216)) AS CODE,
    CAST(NULL AS VARCHAR(16777216)) AS VALUE
WHERE 1 = 0