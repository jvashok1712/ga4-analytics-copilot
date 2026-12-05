-- Grain: one row per order (transaction_id). GA4 can send a purchase twice; keep the first.
select
    transaction_id,
    user_pseudo_id,
    ga_session_id,
    event_date        as order_date,
    event_ts          as order_ts,
    device_category,
    country,
    purchase_revenue_usd as revenue_usd
from {{ ref('stg_ga4__events') }}
where event_name = 'purchase'
  and transaction_id is not null
qualify row_number() over (partition by transaction_id order by event_ts) = 1
