{{ config(materialized='view') }}

SELECT
  'SOCIAL_LOGIN_&_REGISTERED_USERS_UNIQUE' as USER_COUNT_LEVEL,
  count(distinct auditee_identifier) users_count 
from user_event_audit where client_identifier = 'AskMcKinsey' 
and (event_text like '%SocialLogin%' or  event_text = 'Registered')
AND substring(create_at_date,1,10) >= '2025-07-01'
and substring(create_at_date,1,10) <= current_date
UNION ALL
select 
'UNIQUE_ONLY_REGISTERED_USERS' as USER_COUNT_LEVEL,
count(distinct auditee_identifier) users_count 
from user_event_audit where client_identifier = 'AskMcKinsey' 
and  event_text = 'Registered'
AND substring(create_at_date,1,10) >= '2025-07-01'
and substring(create_at_date,1,10) <= current_date
UNION ALL
select 
'SOCIAL_LOGIN_&_REGISTERED_USERS' as USER_COUNT_LEVEL,
count(auditee_identifier) users_count 
from user_event_audit where client_identifier = 'AskMcKinsey' 
and (event_text like '%SocialLogin%' or  event_text = 'Registered')
AND substring(create_at_date,1,10) >= '2025-07-01'
and substring(create_at_date,1,10) <= current_date
UNION ALL
select 
'ONLY_REGISTERED_USERS' as USER_COUNT_LEVEL,
count(auditee_identifier) users_count 
from user_event_audit where client_identifier = 'AskMcKinsey' 
and  event_text = 'Registered'
AND substring(create_at_date,1,10) >= '2025-07-01'
and substring(create_at_date,1,10) <= current_date
