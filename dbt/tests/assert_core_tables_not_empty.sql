-- Guard test: an empty table makes every other test pass trivially.
-- Fails (returns rows) for any core table with zero rows.
with counts as (
    select 'stg_ga4__events' as model, count(*) as n from {{ ref('stg_ga4__events') }}
    union all select 'fct_sessions',   count(*) from {{ ref('fct_sessions') }}
    union all select 'fct_purchases',  count(*) from {{ ref('fct_purchases') }}
    union all select 'dim_users',      count(*) from {{ ref('dim_users') }}
    union all select 'fct_daily_kpis', count(*) from {{ ref('fct_daily_kpis') }}
)
select * from counts where n = 0
