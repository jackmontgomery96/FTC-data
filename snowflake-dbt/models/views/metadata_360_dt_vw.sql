{{ config(materialized='view') }}

WITH sitecoreArticle AS (
        SELECT
              'sitecore article' AS origin
            , sitecore_id
            , title_text
            , industry_name
            , region_name
            , article_type
            , content_type
            , source_name
            , url_text
            , by_author_text
            , CAST(best_guess_publication_date AS DATE) AS best_guess_publication_date
            , practice
            , standard_practice_name
            , abbreviate_standard_practice_name
            , powerhouse
            , randedashboard_name
            , by_nonpartnerauthors_text
        FROM article_info
    ),

    sitecoreBlog AS (
        SELECT
              'sitecore_blog' AS origin
            , sitecore_identifier::STRING AS sitecore_id
            , blog_title_text::STRING AS title_text
            , '' AS industry_name
            , '' AS region_name
            , blog_content_type::STRING AS article_type
            , '' AS content_type
            , '' AS source_name
            , blog_url_text::STRING AS url_text
            , authors_text::STRING AS by_author_text
            , CAST(display_date AS DATE) AS best_guess_publication_date
            , tags_text::STRING AS practice
            , sitesection3_text::STRING AS standard_practice_name
            , '' AS abbreviate_standard_practice_name
            , '' AS powerhouse
            , '' AS randedashboard_name
            , '' AS by_nonpartnerauthors_text
        FROM sitecore_blog_info
    ),

    sitecoreUb AS (
        SELECT
              'sitecore ub' AS origin
            , sitecore_id
            , title AS title_text
            , '' AS industry_name
            , '' AS region_name
            , '' AS article_type
            , content_type_name AS content_type
            , '' AS source_name
            , full_page_url AS url_text
            , '' AS by_author_text
            , CAST(display_date AS DATE) AS best_guess_publication_date
            , practice
            , site_section3 AS standard_practice_name
            , '' AS abbreviate_standard_practice_name
            , '' AS powerhouse
            , '' AS randedashboard_name
            , '' AS by_nonpartnerauthors_text
        FROM sitecore_ub_info
    ),

    combination_metadata AS (
        SELECT * FROM sitecoreArticle
        UNION ALL
        SELECT * FROM sitecoreBlog
        UNION ALL
        SELECT * FROM sitecoreUb
    )

SELECT *
FROM combination_metadata
