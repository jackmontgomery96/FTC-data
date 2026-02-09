{{ config(materialized='view') }}

SELECT *
FROM adobe_app_360_vw_dl
UNION ALL
SELECT *
FROM adobe_web_360_vw_dl
