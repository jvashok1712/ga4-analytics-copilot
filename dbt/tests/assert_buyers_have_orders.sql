-- Singular test: every buyer in dim_users must have at least one order. Returns failing rows.
select user_pseudo_id
from {{ ref('dim_users') }}
where is_buyer and orders = 0
