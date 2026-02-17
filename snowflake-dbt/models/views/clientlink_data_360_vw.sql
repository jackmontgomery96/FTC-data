{{ config(materialized='view') }}

WITH organization_data AS (
    SELECT
        oa.organization_identifier,
        oa.organization_name,
        cli.organization_name AS cli_organization_name,
        oc.transform_organization_name,
        oc.contact_identifier,
        oc.first_name,
        oc.last_name,
        oc.transform_full_name,
        cli.full_name AS cli_full_name,
        oc.email_address_text,
        cli.email_address AS cli_email_address,
        cli.EMAIL_BOUNCE_INDICATOR_L30d AS email_bounce_indicator,
        cli.interaction_path,
        cli.highest_interaction_l6m AS latest_interaction,
        oc.transform_job_title,
        cli.job_title AS cli_job_title,
        cli.job_level AS cli_job_level,
        cli.job_function AS cli_job_function,
        oc.transform_normalize_job_function,
        oc.contact_job_level_standardize_name,
        oc.transform_company_name,
        oc.company_industry_identifier,
        oc.transform_company_industry_name,
        oc.contact_company_name,
        oc.transform_contact_company_name,
        oc.transform_company_industry_identifier,
        oc.derive_company_name,
        oc.derive_company_industry_name,
        oc.firm_alumni_indicator_text,
        oc.active_indicator_text,
        oc.transform_organization_industry_name,
        oc.transform_region_name,
        oc.group_identifier,
        oc.group_name,
        oc.region_name,
        oc.create_date,
        oc.last_modify_date,
        cli.region AS cli_region,
        oc.email_opt_out_indicator,
        oc.related_contact_name,
        oc.level_of_relationship_text,
        oc.zerobounce_status,
        cli.dotcom_flag,
        cli.alumni_flag,
        oa.client_status_name,
        oa.industry_name,
        oa.sub_industry_name,
        oa.client_opportunity_map_indicator,
        oa.client_opportunity_map_country_name,
        oa.client_opportunity_map_industry_name,
        oa.client_opportunity_map_region_name,
        oa.maximum_service_level_last_3_years_text,
        oa.cdm_identifier,
        oa.capiq_identifier,
        oa.capiq_city_name,
        oa.capiq_sector_name,
        oa.capiq_industry_name,
        oa.capiq_sub_industry_name,
        oa.mckinsey_sector_name,
        oa.mckinsey_industry_name,
        oa.mckinsey_sub_industry_name,
        oa.no_of_engagements_last_12_months,
        oa.no_of_engagements_last_18_months,
        oa.no_of_engagements_last_24_months,
        oa.no_of_engagements_last_36_months,
        oa.revenue,
        trim(oa.website_domain_name) AS domain_name,
        oa.mckinsey_industry_segment1,
        oa.mckinsey_industry_subsegment1,
        oa.mckinsey_industry1,
        oa.mckinsey_sector1,
        oa.taxonomy_priority_tag1,
        oa.taxonomy_type1,
        oc.transform_standard_country_name AS country_name
    FROM {{ ref('organization_contact') }} oc 
    LEFT JOIN {{ ref('organization_account') }} oa ON oa.organization_identifier = oc.organization_identifier
    LEFT JOIN {{ ref('crm_level_of_interaction_r_score') }} cli ON oa.organization_identifier = cli.organization_identifier AND oc.contact_identifier = cli.contact_identifier
    WHERE
        NOT (oa.organization_identifier IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0'))
        AND oc.contact_record_type_name = 'Public Contact'
        AND oc.delete_indicator_text = 'false'
        AND oa.delete_indicator_text = FALSE
        AND NOT (LOWER(oc.email_address_text) LIKE '%mckinsey.com%')
)
SELECT
    od.*
FROM organization_data od
