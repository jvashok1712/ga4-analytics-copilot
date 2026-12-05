-- Grain: one row per user_pseudo_id.
with sessions as (select * from {{ ref('fct_sessions') }}),
     orders   as (select * from {{ ref('fct_purchases') }}),

user_sessions as (
    select
        user_pseudo_id,
        min(session_date)                                          as first_seen_date,
        max(session_date)                                          as last_seen_date,
        array_agg(first_touch_source  order by session_start_ts limit 1)[offset(0)] as first_touch_source,
        array_agg(first_touch_medium  order by session_start_ts limit 1)[offset(0)] as first_touch_medium,
        array_agg(device_category     order by session_start_ts limit 1)[offset(0)] as first_device_category,
        array_agg(country             order by session_start_ts limit 1)[offset(0)] as first_country,
        count(*)                                                   as sessions
    from sessions
    group by user_pseudo_id
),

user_orders as (
    select user_pseudo_id, count(*) as orders, sum(revenue_usd) as revenue_usd, min(order_date) as first_order_date
    from orders
    group by user_pseudo_id
)

select
    s.*,
    coalesce(o.orders, 0)        as orders,
    coalesce(o.revenue_usd, 0)   as lifetime_revenue_usd,
    o.first_order_date,
    o.orders is not null         as is_buyer
from user_sessions s
left join user_orders o using (user_pseudo_id)
