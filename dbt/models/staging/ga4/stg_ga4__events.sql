{#-
  Two modes, chosen by the `bq_sandbox` var:
  - Sandbox (free, default): BigQuery sandbox (a) deletes date partitions older than
    60 days (GA4 sample data is from 2020, so a partitioned table ends up empty) and
    (b) blocks DML (MERGE/INSERT/UPDATE), so incremental runs after the first fail.
    So we rebuild a plain clustered table each run. Incremental + snapshots are
    practised in ../dbt_local (DuckDB) instead.
  - Billing enabled (bq_sandbox: false): the production pattern. Partition by day and
    insert_overwrite only the recent partitions.
-#}
{% set sandbox = var('bq_sandbox', true) %}
{{ config(
    materialized=('table' if sandbox else 'incremental'),
    incremental_strategy='insert_overwrite',
    partition_by=(none if sandbox else {'field': 'event_date', 'data_type': 'date'}),
    cluster_by=['event_name', 'user_pseudo_id']
) }}

-- Grain: one row per GA4 event. Flattens the fields we need from nested records.
select
    {{ dbt_utils.generate_surrogate_key([
        'user_pseudo_id', 'event_timestamp', 'event_name', 'to_json_string(event_params)'
    ]) }}                                                     as event_key,
    parse_date('%Y%m%d', event_date)                          as event_date,
    timestamp_micros(event_timestamp)                         as event_ts,
    event_name,
    user_pseudo_id,
    {{ ga4_param('ga_session_id', 'int_value') }}             as ga_session_id,
    {{ ga4_param('page_location') }}                          as page_location,
    {{ ga4_param('engagement_time_msec', 'int_value') }}      as engagement_time_msec,
    device.category                                           as device_category,
    geo.country                                               as country,
    traffic_source.source                                     as first_touch_source,
    traffic_source.medium                                     as first_touch_medium,
    nullif(nullif(ecommerce.transaction_id, '(not set)'), '') as transaction_id,
    ecommerce.purchase_revenue_in_usd                         as purchase_revenue_usd
from {{ source('ga4', 'events') }}
where _table_suffix >= '{{ var("start_date") }}'
{% if is_incremental() %}
  -- reprocess the last 3 days: GA4 events can arrive late
  and _table_suffix >= format_date('%Y%m%d', date_sub((select max(event_date) from {{ this }}), interval 3 day))
{% endif %}
-- GA4 occasionally sends the exact same event twice; keep one so event_key stays unique.
qualify row_number() over (partition by event_key order by event_ts) = 1
