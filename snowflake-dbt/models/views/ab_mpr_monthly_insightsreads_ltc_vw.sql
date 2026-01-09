with web_data as (
    select
        left(report_suite_time, 7) as month_date,
        last_touch_marketing_channel_name,
        count(distinct visitor_id) as web_reader_count,
        sum(case when post_page_event = 0 then 1 else 0 end) as web_read_count
    from web_hit_data
    where
        exclude_hit = 0
        and hit_source not in (5, 7, 8, 9)
        and user_server in (
            'www.mckinsey.com',
            'www.mckinsey.com.br',
            'www.mckinsey.de',
            'covid-tracker.mckinsey.com',
            'www.mckinsey.org'
        )
        and (
            lower(trim(campaign_id_evar_text)) <> 'app'
            and lower(trim(article_source_evar_name)) <> 'mgi in the news'
            and (
                lower(trim(page_type_evar_name)) in ('article', 'article - about us', 'mq page', 'mgi page')
                or lower(trim(site_section_2_evar_name)) = 'featured-insights'
                or (
                    lower(trim(site_section_4_evar_name)) = 'our-insights'
                    and lower(trim(site_section_2_evar_name)) in ('industries', 'business-functions', 'capabilities')
                )
            )
        )
        and (
            post_evar88 is null
            or post_evar88 not in (
                'iPhone MckinseyInsightsApp',
                'Android Mobile MckinseyInsightsApp',
                'iPad MckinseyInsightsApp',
                'MckinseyInsightsApp',
                'Android MckinseyInsightsApp',
                'amazon-kendra',
                'amazon-QBusiness'
            )
        )
        and left(report_suite_time, 10)
            <= to_varchar(dateadd(day, -1, trunc(current_date, 'month')))
    group by 1, 2
),

app_data as (
    select
        left(report_suite_time, 7) as month_date,
        last_touch_marketing_channel_name,
        0 as web_reader_count,
        0 as web_read_count,
        count(distinct visitor_id) as app_reader_count,
        sum(app_read_count) as app_read_count
    from (
        select
            left(report_suite_time, 10) as report_suite_time,
            visitor_id,
            a.last_touch_channel_name as last_touch_marketing_channel_name,
            case when article_view_event_indicator = 1 then 1 else 0 end as app_read_count
        from app_hit_data a
        inner join article_info b
            on replace(replace(a.sitecore_prop_id, '{', ''), '}', '') = b.sitecore_id

        union all

        select
            left(report_suite_time, 10),
            visitor_id,
            a.last_touch_channel_name,
            case when post_page_event = 0 then 1 else 0 end
        from app_hit_data a
    ) a
    group by 1, 2
)

select
    month_date,
    last_touch_marketing_channel_name,
    sum(web_reader_count) as web_reader_count,
    sum(app_reader_count) as app_reader_count,
    sum(web_read_count) as web_read_count,
    sum(app_read_count) as app_read_count,
    sum(web_reader_count + app_reader_count) as total_reader_count,
    sum(web_read_count + app_read_count) as total_read_count
from (
    select *, 0 as app_reader_count, 0 as app_read_count from web_data
    union all
    select * from app_data
)
where month_date >= '2023-01'
group by 1, 2
