{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='session_key'
) }}
-- First run: loads everything that has arrived.
-- Later runs: only the newest day, plus 1 day back to pick up late-arriving data.
-- delete+insert replaces those rows, so reprocessing never creates duplicates.
select
    session_key, user_pseudo_id, session_date, device_category, country,
    first_touch_source, purchased, revenue_usd,
    current_timestamp as loaded_at
from {{ ref('stg_sessions_arrived') }}
{% if is_incremental() %}
where session_date >= (select max(session_date) - interval 1 day from {{ this }})
{% endif %}
