create or replace view AUDIENCE_INSIGHTS_13867_PROD_DB.AIA_DATALAKE.EMD_MESSAGE_TO_CAMPAIGN_MAPPING_VW(
	MESSAGE_IDENTIFIER,
	DEPLOYMENT_IDENTIFIER,
	MESSAGE_NAME,
	CAMPAIGN_IDENTIFIER,
	MAX_ACTION_EVENT_DATE,
	EMAIL_SUB_CATEGORY,
	EMAIL_CATEGORY
) as
WITH data AS (
    SELECT DISTINCT
        message_identifier,
        deployment_identifier,
        message_name,
        subject_line_text,
        campaign_identifier,
        action_event_date
    FROM email_activity_data
    WHERE action_event_date >= '2021-01-01'
      AND action_type_name = 'Click'
      AND campaign_identifier IS NOT NULL
      AND campaign_identifier LIKE '%-eml-%'
      AND campaign_identifier NOT LIKE '%nsl_reg%'
      AND (
            LOWER(link_name) LIKE '%dek%'
         OR LOWER(link_name) LIKE '%insights%'
         OR LOWER(link_name) LIKE '%title%'
         OR LOWER(link_name) LIKE '%body%'
         OR LOWER(link_name) LIKE '%header%'
         OR LOWER(link_name) LIKE '%headline%'
         OR LOWER(link_name) LIKE '%promo%'
         OR LOWER(link_name) LIKE '%logo%'
         OR LOWER(link_name) LIKE '%cta%'
      )
),

campaign_counts AS (
    SELECT
        message_identifier,
        COUNT(DISTINCT campaign_identifier) AS campaign_count
    FROM data
    GROUP BY message_identifier
),

latest_campaign_from_mutiple_campaign AS (
    SELECT
        d.message_identifier,
        d.deployment_identifier,
        d.message_name,
        d.campaign_identifier,
        d.action_event_date,
        ROW_NUMBER() OVER (
            PARTITION BY d.message_identifier,d.deployment_identifier
            ORDER BY d.action_event_date DESC
        ) AS rn
    FROM data d
    INNER JOIN campaign_counts c
        ON d.message_identifier = c.message_identifier
    WHERE c.campaign_count > 1
),

single_campaign AS (
    SELECT
        d.message_identifier,
        d.deployment_identifier,
        d.message_name,
        d.campaign_identifier,
        MAX(d.action_event_date) AS max_action_event_date
    FROM data d
    INNER JOIN campaign_counts c
        ON d.message_identifier = c.message_identifier
    WHERE c.campaign_count = 1
    GROUP BY
        d.message_identifier,
        d.deployment_identifier,
        d.message_name,
        d.campaign_identifier
),

final_data AS (
    SELECT
        message_identifier,
        deployment_identifier,
        message_name,
        campaign_identifier,
        action_event_date
    FROM latest_campaign_from_mutiple_campaign
    WHERE rn = 1

    UNION ALL

    SELECT
        message_identifier,
        deployment_identifier,
        message_name,
        campaign_identifier,
        max_action_event_date AS action_event_date
    FROM single_campaign
)

SELECT
    message_identifier,
    deployment_identifier,
    message_name,
    campaign_identifier,
    action_event_date AS max_action_event_date,

    /* ---------------- EMAIL SUB CATEGORY ---------------- */
    CASE
        WHEN campaign_identifier LIKE '%-dre-%' THEN 'Daily Reads'
        WHEN campaign_identifier LIKE '%-ofl-%' THEN 'Leading Off'
        WHEN campaign_identifier LIKE '%-wkndrd-%' THEN 'Weekend Read'
        WHEN campaign_identifier LIKE '%fivefifty%' THEN 'Quarterly Five Fifty'
        WHEN campaign_identifier LIKE '%-eml-shl-%' THEN 'CEO Shortlist'
        WHEN campaign_identifier LIKE '%-eml-cls-%' THEN 'McKinsey Classics'
        WHEN campaign_identifier LIKE '%-chr-%' THEN 'Week in Charts'
        WHEN campaign_identifier LIKE '%-eml-dtp-%' THEN 'Data Points'
        WHEN campaign_identifier LIKE '%-rld-%' THEN 'Readers & Leaders'
        WHEN campaign_identifier LIKE '%-ttn-%' THEN 'Top Ten Most Popular'
        WHEN campaign_identifier LIKE '%-mtg-%' THEN 'Mind the Gap'
        WHEN campaign_identifier LIKE '%other-eml-nsl-mip-mck%' THEN 'Monthly Highlights'
        WHEN campaign_identifier LIKE '%-dni-%' THEN 'Intersection'
        WHEN campaign_identifier LIKE '%-imp-%' THEN 'Implementation Practice'
        WHEN campaign_identifier LIKE '%-tfm-%' THEN 'Practice - Transformation'
        WHEN campaign_identifier LIKE '%-nxn-%' THEN 'Next Normal'
        WHEN campaign_identifier LIKE '%-onp-%' THEN 'On Point'
        WHEN campaign_identifier LIKE '%arbnsl%' THEN 'Arabic Highlights'
        WHEN campaign_identifier LIKE '%spansl%' OR campaign_identifier LIKE '%des-%' THEN 'Destacados'
        WHEN campaign_identifier LIKE '%portnsl%' THEN 'Destaques'
        WHEN campaign_identifier LIKE '%omcknsl%' THEN 'Only McKinsey Perspectives'
        WHEN campaign_identifier LIKE '%probguide%' THEN 'Mckinsey Guide - Problem Solving'
        WHEN campaign_identifier LIKE '%unstuckguide%' THEN 'McKinsey Guide - Guide to getting unstuck'
        WHEN campaign_identifier LIKE '%excelguide%' THEN 'Mckinsey Guide - Guide to excelling as a leader'
        WHEN campaign_identifier LIKE '%mangguide%' THEN 'Mckinsey Guide - Guide to managing yourself and others'
        WHEN campaign_identifier LIKE '%-mkq-%' THEN 'McKinsey Quarterly'
        WHEN campaign_identifier LIKE '%-moll-%' THEN 'Mckinsey On Lives & Legacies'
        WHEN campaign_identifier LIKE '%-mbl-%' THEN 'McKinsey.com Blog / About Us'
        WHEN campaign_identifier LIKE '%-alt-mhi-%' THEN 'McKinsey Health Institute'
        WHEN campaign_identifier LIKE '%podcast%' THEN 'Podcast'
        WHEN campaign_identifier LIKE '%davos%' THEN 'Davos'
        WHEN campaign_identifier LIKE '%-alt-mgi-%' THEN 'McKinsey Global Institute'
        WHEN campaign_identifier LIKE '%-crswd-%' THEN 'The McKinsey Crossword'
        WHEN campaign_identifier LIKE '%-alt-mat-%' THEN 'Author Talks'
        WHEN campaign_identifier LIKE '%-mst-%' THEN 'Insights to Impact'
        WHEN campaign_identifier LIKE '%-alt-dmk-%' THEN 'Digital McKinsey'
        WHEN campaign_identifier LIKE '%-mexp-%' THEN 'Explainers'
        WHEN campaign_identifier LIKE '%-alt-blg%' THEN 'McKinsey Blogs - New at McKinsey'
        WHEN campaign_identifier LIKE '%-alt-mem-%' THEN 'McKinsey Institute for Economic Mobility'
        WHEN REGEXP_LIKE(campaign_identifier, '-alt-(bnk|ret|ma|mop|rar|tmt|msc|gep|gem|dna|ain|pop|lfs|mhi|nos|can|eur|aus|chn|swe)') THEN 'Practice / Region / Country'
        WHEN campaign_identifier LIKE '%-mop-%' THEN 'Practice - Ops'
        WHEN campaign_identifier LIKE '%-pub-%' THEN 'Cells - Publishing'
        ELSE 'Other'
    END AS email_sub_category,

    /* ---------------- EMAIL CATEGORY ---------------- */
    CASE
        WHEN campaign_identifier LIKE '%-gui-%'
          OR campaign_identifier LIKE '%emailguide%'
          OR campaign_identifier LIKE '%confirmguide%'
          OR campaign_identifier LIKE '%mangguide%'
          OR campaign_identifier LIKE '%probguide%'
          OR campaign_identifier LIKE '%unstuckguide%'
          OR campaign_identifier LIKE '%excelguide%'
            THEN 'Guide'

        WHEN campaign_identifier LIKE '%onb_%'
          OR campaign_identifier LIKE '%-nur-%'
          OR campaign_identifier LIKE '%-rtm-%'
          OR REGEXP_LIKE(campaign_identifier, 'other-eml-(sr|or)[0-9]+-')
            THEN 'Onboarding'

        WHEN campaign_identifier LIKE '%-nsl-%'
          OR campaign_identifier LIKE '%wkndrd%'
          OR campaign_identifier LIKE '%fivefifty%'
          OR campaign_identifier LIKE '%ofl%'
          OR campaign_identifier LIKE '%ttn%'
          OR campaign_identifier LIKE '%cls%'
          OR campaign_identifier LIKE '%shl%'
          OR campaign_identifier LIKE '%rld%'
          OR campaign_identifier LIKE '%chr%'
          OR campaign_identifier LIKE '%dtp%'
          OR campaign_identifier LIKE '%mhl%'
          OR campaign_identifier LIKE '%mtg%'
          OR campaign_identifier LIKE '%omcknsl%'
          OR campaign_identifier LIKE '%spansl%'
          OR campaign_identifier LIKE '%portnsl%'
          OR campaign_identifier LIKE '%arbnsl%'
          OR campaign_identifier LIKE '%onp%'
          OR campaign_identifier LIKE '%dre%'
          OR campaign_identifier LIKE '%des%'
          OR campaign_identifier LIKE '%dni%'
          OR campaign_identifier LIKE '%nxn%'
            THEN 'Newsletter'

        WHEN campaign_identifier LIKE '%-alt-%'
          OR campaign_identifier LIKE '%podcast%'
          OR campaign_identifier LIKE '%davos%'
          OR campaign_identifier LIKE '%theme-eml%'
          OR campaign_identifier LIKE '%meetpartners%'
          OR campaign_identifier LIKE '%bundle%'
            THEN 'Alert'

        ELSE 'Other'
    END AS email_category
FROM final_data;
