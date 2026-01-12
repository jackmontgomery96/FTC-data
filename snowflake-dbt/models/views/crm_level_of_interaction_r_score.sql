{{ config(materialized='view') }}

select * from CD_ANALYTICS.CA_PROD.RPTNG_SEGMENTATION;