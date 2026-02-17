{{ config(materialized='view', enabled=false) }}

SELECT *
FROM ALUMNI_CENTER3_10037_UAT_DB.ALUMNI_DB.USER_WORK_EXPERIENCE_MV_AC3
