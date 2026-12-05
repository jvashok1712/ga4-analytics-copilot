-- Grain: one row per session. GA4 definition of engaged: >10s, 2+ page views, or a conversion.
select
    *,
    (engagement_seconds > 10 or page_views >= 2 or purchased) as is_engaged
from {{ ref('int_sessions') }}
