-- Fails if the incremental model is missing the latest day that has arrived.
select max(session_date) as latest
from {{ ref('inc_sessions') }}
having max(session_date) < (select max(session_date) from {{ ref('stg_sessions_arrived') }})
