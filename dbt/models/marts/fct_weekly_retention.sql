-- Grain: one row per (cohort_week, weeks_since_first_seen). Classic retention triangle.
with users as (
    select user_pseudo_id, date_trunc(first_seen_date, week(monday)) as cohort_week
    from {{ ref('dim_users') }}
),
activity as (
    select distinct user_pseudo_id, date_trunc(session_date, week(monday)) as active_week
    from {{ ref('fct_sessions') }}
),
joined as (
    select u.cohort_week, date_diff(a.active_week, u.cohort_week, week) as weeks_since_first_seen, u.user_pseudo_id
    from users u join activity a using (user_pseudo_id)
),
cohort_size as (select cohort_week, count(*) as cohort_users from users group by 1)

select
    j.cohort_week,
    j.weeks_since_first_seen,
    c.cohort_users,
    count(distinct j.user_pseudo_id)                              as retained_users,
    safe_divide(count(distinct j.user_pseudo_id), c.cohort_users) as retention_rate
from joined j
join cohort_size c using (cohort_week)
group by 1, 2, 3
