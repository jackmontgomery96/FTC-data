{{ config(materialized='view') }}

SELECT
  organization_name,
  count(DISTINCT parent_contact_identifier) AS unique_visitor_count,
  count(*) AS page_view_count
FROM (
  SELECT
    *,
    row_number() OVER (
      PARTITION BY parent_contact_identifier, sitecore_id, substring(a.activity_timestamp, 1, 16)
      ORDER BY smartshare_indicator ASC
    ) AS deduplication_rank
  FROM (
    SELECT
      c.transform_company_name AS organization_name,
      c.parent_contact_identifier,
      ma.sitecore_id,
      replace(ma.activity_timestamp, 'T', ' ') AS activity_timestamp,
      0 AS smartshare_indicator
    FROM
      (
        (marketing_activity ma
          INNER JOIN (
            SELECT
              sitecore_id,
              title_text AS article_title,
              url_text,
              practice AS publication_practice,
              contributory_practice_name,
              standard_practice_name,
              best_guess_publication_date AS publication_date,
              replace(by_author_text, '|', ', ') AS author_name
            FROM article_info a
          ) a ON (
            a.url_text = replace(split_part(ma.url_text, '?', 1), '/digital-mckinsey/', '/mckinsey-digital/')
          ))
        INNER JOIN (
          SELECT
            c.*,
            o.client_opportunity_map_indicator,
            o.description_text,
            o.client_opportunity_map_industry_name,
            o.client_opportunity_map_region_name,
            o.maximum_service_level_last_3_years_text,
            o.short_name_identifier,
            o.cdm_identifier,
            (CASE
              WHEN i.industry_name IS NULL THEN c.transform_company_industry_name
              ELSE i.industry_name
            END) AS industry_name
          FROM
            (organization_contact c
              LEFT JOIN organization_account o ON (o.organization_identifier = c.transform_organization_identifier))
            LEFT JOIN organization_industry_reference i ON (trim(i.industry_slug) = trim(c.transform_company_industry_name))
        ) c ON (c.contact_identifier = ma.clientlink_contact_identifier)
      )
    WHERE
      (NOT (ma.contact_email_address_text LIKE '%mckinsey.com'))
      AND (ma.activity_date >= TO_DATE(DATEADD(month, -1, DATE_TRUNC('month', current_date))))
      AND (ma.activity_date < TO_DATE(DATEADD(month, 0, DATE_TRUNC('month', current_date))))
    UNION ALL
    SELECT
      c.transform_company_name AS organization_name,
      c.parent_contact_identifier,
      a.sitecore_id,
      replace(h.report_suite_time, 'T', ' ') AS activity_timestamp,
      1 AS smartshare_indicator
    FROM (
        SELECT
          *,
          row_number() OVER (
            PARTITION BY a.contact_identifier, a.sitecore_id, substring(a.report_suite_time, 1, 16)
            ORDER BY report_suite_time DESC
          ) AS rn
        FROM (
          SELECT
            substr(report_suite_time, 1, 10) AS dt,
            replace(replace(sitecore_evar_id, '}', ''), '{', '') AS sitecore_id,
            report_suite_time,
            post_page_event,
            post_evar86 AS contact_identifier
          FROM web_hit_data
          WHERE
            (dt >= TO_DATE(DATEADD(month, -1, DATE_TRUNC('month', current_date))))
            AND (dt < TO_DATE(DATEADD(month, 0, DATE_TRUNC('month', current_date))))
            AND (post_evar86 <> '')
            AND (exclude_hit = 0)
            AND (NOT (hit_source IN (5, 7, 8, 9)))
            AND (post_page_event = 0)
          UNION ALL
          SELECT
            substr(report_suite_time, 1, 10) AS dt,
            replace(replace(sitecore_evar_id, '}', ''), '{', '') AS sitecore_id,
            report_suite_time,
            post_page_event,
            (CASE
              WHEN (ltrim(rtrim(smartshare_evar_id_text)) = '' OR smartshare_evar_id_text IS NULL)
                THEN split_part(campaign_id_evar_text, 'cl4p-', 2)
              ELSE smartshare_evar_id_text
            END) AS contact_identifier
          FROM web_hit_data
          WHERE
            (dt >= TO_DATE(DATEADD(month, -1, DATE_TRUNC('month', current_date))))
            AND (dt < TO_DATE(DATEADD(month, 0, DATE_TRUNC('month', current_date))))
            AND ((smartshare_evar_id_text <> '') OR (campaign_id_evar_text LIKE 'cl4p%'))
            AND (exclude_hit = 0)
            AND (NOT (hit_source IN (5, 7, 8, 9)))
            AND (post_page_event = 0)
          UNION ALL
          SELECT
            substr(report_suite_time, 1, 10) AS dt,
            replace(replace(sitecore_prop_id, '}', ''), '{', '') AS sitecore_id,
            report_suite_time,
            post_page_event,
            (CASE
              WHEN (ltrim(rtrim(smartshare_evar_id_text)) = '' OR smartshare_evar_id_text IS NULL)
                THEN split_part(campaign_id_evar_text, 'cl4p-', 2)
              ELSE smartshare_evar_id_text
            END) AS contact_identifier
          FROM web_hit_data
          WHERE
            (dt >= TO_DATE(DATEADD(month, -1, DATE_TRUNC('month', current_date))))
            AND (dt < TO_DATE(DATEADD(month, 0, DATE_TRUNC('month', current_date))))
            AND ((smartshare_evar_id_text <> '') OR (campaign_id_evar_text LIKE 'cl4p%'))
            AND (exclude_hit = 0)
            AND (NOT (hit_source IN (5, 7, 8, 9)))
            AND (post_page_event = 0)
        ) a
      ) h
      INNER JOIN (
        SELECT
          sitecore_id,
          title_text AS article_title,
          url_text,
          practice AS publication_practice,
          contributory_practice_name,
          standard_practice_name,
          best_guess_publication_date AS publication_date,
          replace(by_author_text, '|', ', ') AS author_name
        FROM article_info a
      ) a ON (a.sitecore_id = h.sitecore_id)
      INNER JOIN (
        SELECT
          c.*,
          o.client_opportunity_map_indicator,
          o.description_text,
          o.client_opportunity_map_industry_name,
          o.client_opportunity_map_region_name,
          o.maximum_service_level_last_3_years_text,
          o.short_name_identifier,
          o.cdm_identifier,
          (CASE
            WHEN i.industry_name IS NULL THEN c.transform_company_industry_name
            ELSE i.industry_name
          END) AS industry_name
        FROM
          (organization_contact c
            LEFT JOIN organization_account o ON (o.organization_identifier = c.transform_organization_identifier))
          LEFT JOIN organization_industry_reference i ON (trim(i.industry_slug) = trim(c.transform_company_industry_name))
        WHERE c.contact_record_type_name <> 'Firm Contact'
      ) c ON (c.contact_identifier = h.contact_identifier)
    WHERE
      h.rn = 1
      AND c.transform_company_name <> 'McKinsey and Company, Inc.'
  ) a
  ORDER BY
    a.smartshare_indicator ASC,
    a.parent_contact_identifier ASC,
    a.sitecore_id ASC,
    a.activity_timestamp ASC
) Article
WHERE
  deduplication_rank = 1
  AND organization_name <> ''
GROUP BY organization_name
ORDER BY
  count(DISTINCT parent_contact_identifier) DESC,
  count(*) DESC;