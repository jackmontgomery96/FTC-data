{{ config(materialized='view') }}

WITH total_reads_data AS (
    SELECT
        dt,
        newsletter_name,
        CASE 
            WHEN section IN ('MGI', 'MHI', 'practice') 
            THEN 'Practices & Institutes' 
            ELSE section 
        END AS section_group,
        SUM(page_view_count) AS total_reads
    FROM email_dashboard_reads_section_parquet_vw
    GROUP BY dt, newsletter_name, section_group
),

total_email_reads_data AS (
    SELECT
        dt,
        newsletter_name,
        CASE 
            WHEN section IN ('MGI', 'MHI', 'practice') 
            THEN 'Practices & Institutes' 
            ELSE section 
        END AS section_group,
        SUM(page_view_count) AS total_email_reads
    FROM email_dashboard_email_reads_section_parquet_vw
    GROUP BY dt, newsletter_name, section_group
),

total_email_circulation_reads_data AS (
    SELECT
        dt,
        newsletter_name,
        CASE 
            WHEN section IN ('MGI', 'MHI', 'practice') 
            THEN 'Practices & Institutes' 
            ELSE section 
        END AS section_group,
        SUM(recirculation_count) AS recirculation_reads_count
    FROM {{ ref('email_dashboard_section_recirculation_parquet_vw') }}
    GROUP BY dt, newsletter_name, section_group
),

n_code_mapping AS (
    SELECT DISTINCT
        business_function,
        UPPER(
            CASE 
                WHEN ncodes IS NULL OR ncodes = '' OR ncodes = 'alerts' 
                THEN 'ALERTS' 
                ELSE ncodes 
            END
        ) AS N_CODE
    FROM emd_ncodes_mapping_table
    WHERE CASE 
            WHEN ncodes IS NULL OR ncodes = '' 
            THEN 'ALERTS' 
            ELSE ncodes 
          END NOT IN ('N18', 'N07', 'N13') 
        AND list <> ''
)

SELECT
    web_reads.dt,
    web_reads.section_group,
    n_code_mapping.business_function AS email_list,
    web_reads.total_reads AS total_page_reads,
    email_reads.total_email_reads AS total_email_page_reads,
    recirculate.recirculation_reads_count AS total_recirculation_reads
FROM total_reads_data web_reads
LEFT JOIN total_email_reads_data email_reads 
    ON web_reads.dt = email_reads.dt 
    AND web_reads.section_group = email_reads.section_group 
    AND web_reads.newsletter_name = email_reads.newsletter_name
LEFT JOIN total_email_circulation_reads_data recirculate 
    ON email_reads.dt = recirculate.dt 
    AND email_reads.section_group = recirculate.section_group 
    AND email_reads.newsletter_name = recirculate.newsletter_name
LEFT JOIN n_code_mapping 
    ON UPPER(SPLIT_PART(web_reads.newsletter_name, '_', 1)) = n_code_mapping.N_CODE
