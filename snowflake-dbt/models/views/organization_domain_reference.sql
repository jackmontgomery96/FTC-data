{{ config(materialized='view') }}

WITH domain_reference_data AS (
    SELECT DISTINCT
      organization_domain_reference_dl_key AS organization_domain_reference_dl_key_tgt,
      account_identifier,
      domain_name
    FROM
      {{ ref('organization_domain_reference_history') }}
  ),
  organization_account_data AS (
    SELECT DISTINCT
      organization_account_dl_key,
      organization_identifier AS account_identifier,
      client_opportunity_map_indicator,
      website_domain_name AS domain_name
    FROM
      {{ ref('organization_account') }}
    WHERE
      organization_identifier <> '001o000000HWZKJAA5'
  ),
  -- Step 1: Flatten the domains first into an intermediate CTE
  flattened_domains AS (
    SELECT
      source.organization_account_dl_key,
      source.account_identifier,
      source.client_opportunity_map_indicator,
      TRIM(t.value::string) AS trimmed_domain_name
    FROM
      organization_account_data AS source,
      LATERAL FLATTEN(input => SPLIT(source.domain_name, ',')) AS t
    WHERE
      TRIM(t.value::string) <> ''
  )
-- Step 2: Now perform the LEFT JOIN on the flattened data
SELECT DISTINCT
  target.organization_domain_reference_dl_key_tgt,
  source.account_identifier,
  source.trimmed_domain_name AS domain_name,
  source.organization_account_dl_key,
  (
    CASE
      WHEN source.account_identifier IN ('0018X00003EQ3uvQAD', '001o000000DiLKWAA3', '001o000000xG6WUAA0')
      THEN 0
      ELSE source.client_opportunity_map_indicator
    END
  ) AS client_opportunity_map_indicator
FROM
  flattened_domains AS source
LEFT JOIN
  domain_reference_data AS target
  ON source.account_identifier = target.account_identifier
  AND source.trimmed_domain_name = target.domain_name
