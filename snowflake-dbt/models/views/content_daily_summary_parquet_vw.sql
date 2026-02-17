{{ config(materialized='view') }}

WITH
  metadata_info AS (
    SELECT
      'Article' AS type,
      sitecore_id,
      title_text,
      content_type,
      article_type,
      url_text,
      source_name,
      standard_practice_name,
      abbreviate_standard_practice_name,
      by_author_text,
      best_guess_publication_date AS publication_date,
      randedashboard_name AS must_win_client_themes,
      by_nonpartnerauthors_text AS non_partner_authors
    FROM {{ ref('article_info') }}
    WHERE title_text <> ''
    UNION ALL
    SELECT
      CASE
        WHEN SPLIT_PART(blog_url_text, '/', 4) IN ('industries', 'capabilities', 'business-functions') THEN 'Knowledge Blog'
        WHEN SPLIT_PART(blog_url_text, '/', 5) = 'new-at-mckinsey-blog' THEN 'NAM Blog'
      END AS type,
      sitecore_identifier AS sitecore_id,
      blog_title_text AS title_text,
      blog_content_type AS content_type,
      NULL AS article_type,
      blog_url_text AS url_text,
      NULL AS source_name,
      blog_practice_name AS standard_practice_name,
      blog_practice_name AS abbreviate_standard_practice_name,
      authors_text AS by_author_text,
      display_date AS publication_date,
      NULL AS must_win_client_themes,
      NULL AS non_partner_authors
    FROM {{ ref('sitecore_blog_info') }}
    WHERE blog_title_text <> ''
    UNION ALL
    SELECT
      'UB_Page' AS type,
      sitecore_id,
      TRIM(title) AS title_text,
      content_type_name AS content_type,
      'UB' AS article_type,
      full_page_url AS url_text,
      NULL AS source_name,
      CASE WHEN practice = '' THEN REPLACE(site_section3, '-', ' ') ELSE practice END AS standard_practice_name,
      CASE WHEN practice = '' THEN REPLACE(site_section3, '-', ' ') ELSE practice END AS abbreviate_standard_practice_name,
      NULL AS by_author_text,
      best_guess_publication_date AS publication_date,
      NULL AS must_win_client_themes,
      NULL AS non_partner_authors
    FROM {{ ref('sitecore_ub_info') }}
    WHERE title <> ''
      AND (
        content_type_name IN ('Article', 'Article - About Us', 'Featured insights', 'MQ page', 'Impact Story', 'Impact Stories', 'Report', 'MGI page', 'Case Study', 'Case Studies')
        OR SPLIT_PART(full_page_url, '/', 4) IN ('featured-insights')
        OR (SPLIT_PART(full_page_url, '/', 6) = 'our-insights' AND SPLIT_PART(full_page_url, '/', 4) IN ('industries', 'business-functions', 'capabilities'))
      )
  ),
  dotcom_traffic AS (
    SELECT
      a.sitecore_id,
      dt AS traffic_date,
      SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_view_count,
      SUM(social_media_shares_event_indicator) AS social_share_count,
      CASE WHEN dt <= '2021-02-28' THEN SUM(download_event_indicator) ELSE 0 END AS download_attempt_count,
      CASE WHEN dt >= '2021-03-01' THEN SUM(download_success_event_indicator) ELSE 0 END AS download_success_count,
      SUM(save_success_event_indicator) AS save_success_count
    FROM {{ ref('article_practice_summary') }} a
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND LOWER(user_server) IN ('www.mckinsey.com', 'www.mckinsey.com.br', 'www.mckinsey.de', 'covid-tracker.mckinsey.com', 'www.mckinsey.org')
      AND (
        post_evar88_ua_text NOT IN (
          'iPhone MckinseyInsightsApp', 'Android Mobile MckinseyInsightsApp', 'iPad MckinseyInsightsApp', 'MckinseyInsightsApp', 'Android MckinseyInsightsApp',
          'amazon-kendra', 'amazon-QBusiness', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.6261.69 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Safari/537.36',
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
          'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.69 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.6478.36 Safari/537.36',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.6422.78 Safari/537.36',
          'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.6723.58 Mobile Safari/537.36 (compatible; Google-CloudVertexBot; +https://cloud.google.com/enterprise-search)'
        ) OR post_evar88_ua_text IS NULL
      )
    GROUP BY a.sitecore_id, dt
  ),
  app_traffic AS (
    SELECT
      sitecore_evar_id AS sitecore_id,
      dt AS traffic_date,
      SUM(page_view_count) AS app_page_view_count,
      SUM(article_page_view_count) AS app_content_view_count
    FROM {{ ref('app_hit_data_daily_summary') }} h
    GROUP BY sitecore_evar_id, dt
  ),
  app_share_save AS (
    SELECT
      REPLACE(REPLACE(sitecore_evar_id, '{', ''), '}', '') AS sitecore_id,
      SUBSTR(report_suite_time, 1, 10) AS traffic_date,
      SUM(share_article_event_indicator) AS app_social_share_count,
      SUM(save_article_event_indicator) AS app_save_article_count
    FROM {{ ref('app_hit_data') }}
    WHERE exclude_hit = 0
      AND hit_source NOT IN (5, 7, 8, 9)
      AND SUBSTR(report_suite_time, 1, 10) >= '2019-07-01'
      AND SUBSTR(report_suite_time, 1, 10) <= (
        SELECT MAX(date)
        FROM {{ ref('web_load_control_file') }}
      )
    GROUP BY REPLACE(REPLACE(sitecore_evar_id, '{', ''), '}', ''), SUBSTR(report_suite_time, 1, 10)
  ),
  total_traffic AS (
    SELECT
      COALESCE(d.sitecore_id, a.sitecore_id) AS sitecore_id,
      COALESCE(d.traffic_date, a.traffic_date) AS traffic_date,
      COALESCE(d.page_view_count, 0) AS page_view_count,
      COALESCE(d.social_share_count, 0) AS social_share_count,
      COALESCE(d.download_attempt_count, 0) AS download_attempt_count,
      COALESCE(d.download_success_count, 0) AS download_success_count,
      COALESCE(d.save_success_count, 0) AS save_success_count,
      COALESCE(a.app_content_view_count, 0) AS app_content_view_count,
      COALESCE(a.app_page_view_count, 0) AS app_page_view_count
    FROM dotcom_traffic d
    FULL OUTER JOIN app_traffic a
      ON d.sitecore_id = a.sitecore_id
      AND d.traffic_date = a.traffic_date
  )
SELECT
  m.*,
  t.traffic_date,
  t.page_view_count,
  t.app_content_view_count,
  t.app_page_view_count,
  t.social_share_count,
  (t.download_attempt_count + t.download_success_count) AS total_download_count,
  t.save_success_count,
  COALESCE(s.app_social_share_count, 0) AS app_social_share_count,
  COALESCE(s.app_save_article_count, 0) AS app_save_article_count
FROM total_traffic t
INNER JOIN metadata_info m ON t.sitecore_id = m.sitecore_id
LEFT JOIN app_share_save s ON t.sitecore_id = s.sitecore_id AND s.traffic_date = t.traffic_date