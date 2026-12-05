-- Grain: one row per day. Feeds the digest, anomaly detection and the agent.
with sessions as (select * from {{ ref('fct_sessions') }}),
     orders   as (select * from {{ ref('fct_purchases') }}),

s as (
    select
        session_date                              as kpi_date,
        count(distinct user_pseudo_id)            as active_users,
        count(*)                                  as sessions,
        countif(is_engaged)                       as engaged_sessions,
        countif(added_to_cart)                    as cart_sessions,
        countif(purchased)                        as purchase_sessions
    from sessions
    group by 1
),
o as (
    select order_date as kpi_date, count(*) as orders, sum(revenue_usd) as revenue_usd,
           count(distinct user_pseudo_id) as purchasers
    from orders
    group by 1
)

select
    s.*,
    coalesce(o.orders, 0)        as orders,
    coalesce(o.purchasers, 0)    as purchasers,
    coalesce(o.revenue_usd, 0)   as revenue_usd,
    safe_divide(s.purchase_sessions, s.sessions)        as session_conversion_rate,
    safe_divide(coalesce(o.revenue_usd, 0), s.active_users) as revenue_per_active_user
from s
left join o using (kpi_date)
