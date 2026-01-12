{{ config(materialized='view') }}

SELECT 
    a.dt AS traffic_date,
    a.office AS office_name,
    a.url AS url_text,
    b.page_type,
    c.traffic_type_office AS office_traffic_type,
    d.page_name AS page_name,
    a.page_views AS page_view_count,
    a.unique_visitors AS visitor_count,
    a.visits AS visit_count,
    a.total_time_spent AS total_time_spent_count
FROM (
    SELECT 
        dt,
        Office,
        url,
        SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS Page_Views,
        COUNT(DISTINCT visitor_ID) AS Unique_Visitors,
        COUNT(DISTINCT visits) AS Visits,
        SUM(pageTime) AS Total_Time_Spent
    FROM office_summary
    WHERE office <> '' 
        AND office IS NOT NULL 
        AND url <> '' 
        AND LOWER(site_section_2_name) <> 'alumni'
    GROUP BY dt, Office, url
) a
LEFT JOIN (
    SELECT * FROM (
        SELECT 
            ac.*,
            ROW_NUMBER() OVER (PARTITION BY dedupeKey ORDER BY page_views DESC) AS RK1
        FROM (
            SELECT 
                dt,
                Office,
                url,
                page_type_name AS Page_Type,
                CONCAT(CONCAT(dt, Office), url) AS dedupeKey,
                SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_views
            FROM office_summary
            WHERE office <> '' 
                AND office IS NOT NULL 
                AND url <> '' 
                AND LOWER(site_section_2_name) <> 'alumni'
            GROUP BY dt, Office, url, page_type_name
        ) ac
    )
    WHERE RK1 = 1
) b ON (a.dt = b.dt AND a.office = b.office AND a.url = b.url)
LEFT JOIN (
    SELECT * FROM (
        SELECT 
            ac.*,
            ROW_NUMBER() OVER (PARTITION BY dedupeKey ORDER BY page_views DESC) AS RK1
        FROM (
            SELECT 
                dt,
                Office,
                url,
                Traffic_Type_Office,
                CONCAT(CONCAT(dt, Office), url) AS dedupeKey,
                SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_views
            FROM office_summary
            WHERE office <> '' 
                AND office IS NOT NULL 
                AND url <> '' 
                AND LOWER(site_section_2_name) <> 'alumni'
            GROUP BY dt, Office, url, Traffic_Type_Office
        ) ac
    )
    WHERE RK1 = 1
) c ON (a.dt = c.dt AND a.office = c.office AND a.url = c.url)
LEFT JOIN (
    SELECT * FROM (
        SELECT 
            ac.*,
            ROW_NUMBER() OVER (PARTITION BY dedupeKey ORDER BY page_views DESC) AS RK1
        FROM (
            SELECT 
                dt,
                Office,
                url,
                page_type_name AS Page_Name,
                CONCAT(CONCAT(dt, Office), url) AS dedupeKey,
                SUM(CASE WHEN post_page_event = 0 THEN 1 ELSE 0 END) AS page_views
            FROM office_summary
            WHERE office <> '' 
                AND office IS NOT NULL 
                AND url <> '' 
                AND LOWER(site_section_2_name) <> 'alumni'
            GROUP BY dt, Office, url, page_type_name
        ) ac
    )
    WHERE RK1 = 1
) d ON (a.dt = d.dt AND a.office = d.office AND a.url = d.url)
WHERE a.page_views > 0;