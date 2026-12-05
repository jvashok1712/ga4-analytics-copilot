-- Grain: one row per session (user_pseudo_id + ga_session_id).
with events as (
    select * from {{ ref('stg_ga4__events') }}
    where ga_session_id is not null
)

select
    {{ dbt_utils.generate_surrogate_key(['user_pseudo_id', 'ga_session_id']) }} as session_key,
    user_pseudo_id,
    ga_session_id,
    min(event_date)                                    as session_date,
    min(event_ts)                                      as session_start_ts,
    max(event_ts)                                      as session_end_ts,
    any_value(device_category)                         as device_category,
    any_value(country)                                 as country,
    any_value(first_touch_source)                      as first_touch_source,
    any_value(first_touch_medium)                      as first_touch_medium,
    countif(event_name = 'page_view')                  as page_views,
    logical_or(event_name = 'view_item')               as viewed_item,
    logical_or(event_name = 'add_to_cart')             as added_to_cart,
    logical_or(event_name = 'begin_checkout')          as began_checkout,
    logical_or(event_name = 'purchase')                as purchased,
    sum(coalesce(engagement_time_msec, 0)) / 1000      as engagement_seconds,
    sum(case when event_name = 'purchase' then coalesce(purchase_revenue_usd, 0) else 0 end) as revenue_usd
from events
group by user_pseudo_id, ga_session_id
