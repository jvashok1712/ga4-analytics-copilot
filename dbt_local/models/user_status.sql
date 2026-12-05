-- Grain: one row per user, as of replay_date. The snapshot tracks how this changes over time.
with orders as (
    select user_pseudo_id, count(*) as orders, sum(revenue_usd) as lifetime_revenue_usd
    from {{ source('landed', 'fct_purchases') }}
    where order_date <= cast('{{ var("replay_date") }}' as date)
    group by 1
)
select
    s.user_pseudo_id,
    count(*)                              as sessions,
    max(s.session_date)                   as last_seen_date,
    coalesce(any_value(o.orders), 0)      as orders,
    coalesce(any_value(o.lifetime_revenue_usd), 0) as lifetime_revenue_usd,
    any_value(o.orders) is not null       as is_buyer
from {{ ref('inc_sessions') }} s
left join orders o using (user_pseudo_id)
group by 1
