{{ config(materialized='view', enabled=false) }}

SELECT *
FROM ALUMNI_CENTER3_10037_UAT_DB.ALUMNI_DB.USER_DATA_MV_AC3
