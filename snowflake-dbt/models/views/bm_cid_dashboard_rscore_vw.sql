{{ config(materialized='view') }}

SELECT
  CAST(A.dt AS DATE) AS date_d,
        C.visitor_id AS Identified_Visitors,
        CASE WHEN C.CL_identifier IS NULL THEN 'N' ELSE 'Y' END AS CL_Mark,
        CASE WHEN (C.visitor_id IS NOT NULL) AND (C.CL_identifier = 1) THEN 1 ELSE 0 END AS COM_identifier,
        CASE WHEN C.organization_name IS NULL THEN 'Others' ELSE C.organization_name END AS COM_Name,
        CASE WHEN B.COM_identifier IS NULL THEN 0 ELSE B.COM_identifier END AS COM_DB_identifier,
        CASE WHEN B.organization_name IS NULL THEN 'Others' ELSE B.organization_name END AS COM_DB_Name
    FROM {{ ref('bm_cid_dashboard') }} A
    LEFT JOIN (SELECT DISTINCT * FROM {{ ref('bm_client_link_data_vw') }}
              where BUSINESSGROUP is not NULL 
              AND BUSINESSGROUP != ''
              ) C
        ON A.visitor_id = C.visitor_id
    LEFT JOIN (SELECT DISTINCT
            visitor_id,
            COM_identifier,
            organization_name
        FROM (
            SELECT *
            FROM (
                SELECT
                    visitor_id,
                    COM_identifier,
                    organization_name,
                    RANK() OVER (PARTITION BY visitor_id ORDER BY CAST(dt AS DATE) DESC) AS rn
                FROM bm_com_companies_vw
                WHERE TRIM(BUSINESSGROUP) = 'COM' and BUSINESSGROUP IS NOT NULL
            )
            WHERE rn = 1
        )
    ) B ON A.visitor_id = B.visitor_id
    LEFT JOIN web_visitor_all_psid_rscore_vw rs ON rs.visitor_id = A.visitor_id
    WHERE
        A.persistance_cid LIKE '%mbm%'
        AND A.dt >= '2025-01-01'
        AND A.campaign_description IS NOT NULL
        AND NOT (A.campaign_description IN ('', ' ', 'cid=pls', 'b'))
