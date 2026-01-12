{{ config(materialized='view') }}

SELECT
  sequence_number,
  prior52_week_sequence_number,
  source,
  week_begin_date,
  hitvisits,
  page_view,
  hitvisitors
FROM
  weekly_52_week_prior_summary_new;