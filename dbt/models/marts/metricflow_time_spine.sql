-- One row per calendar day. MetricFlow joins metrics to this to fill gaps and build cumulative metrics.
{{ config(materialized='table') }}
select day as date_day
from unnest(generate_date_array('2020-10-01', '2021-03-31')) as day
