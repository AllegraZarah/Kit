-- One row per creator per week (week ending Sunday, plus the as-of date).
-- Four expansion signals; a creator is flagged for a sales call at two or more.
-- Thresholds are placeholders for Sales and RevOps to set.
with weeks as (
    select distinct list_on as week_ending
    from {{ ref('int_creator_list_size_daily') }}
    where list_on >= cast('2026-01-04' as date)
        and (dayofweek(list_on) = 0 or list_on = cast('{{ var("as_of_date") }}' as date))
),

list_size as (
    select
        l.creator_id,
        w.week_ending,
        l.active_subscribers,
        l90.active_subscribers as active_subscribers_90d_ago
    from weeks as w
    inner join {{ ref('int_creator_list_size_daily') }} as l
        on l.list_on = w.week_ending
    inner join {{ ref('int_creator_list_size_daily') }} as l90
        on l90.creator_id = l.creator_id
        and l90.list_on = w.week_ending - 90
),

revenue as (
    select
        w.week_ending,
        p.creator_id,
        sum(p.net_amount_usd) filter (where p.purchased_on > w.week_ending - 90) as revenue_last_90d,
        sum(p.net_amount_usd) filter (where p.purchased_on <= w.week_ending - 90) as revenue_prior_90d,
        count(distinct p.product_id) filter (where p.purchased_on > w.week_ending - 90) as products_sold_last_90d
    from weeks as w
    inner join {{ ref('fct_purchases') }} as p
        on p.purchased_on > w.week_ending - 180
        and p.purchased_on <= w.week_ending
    group by 1, 2
),

next_tier as (
    select
        l.creator_id,
        l.week_ending,
        min(t.subscriber_limit) as next_tier_limit
    from list_size as l
    inner join {{ ref('plan_tiers') }} as t
        on t.subscriber_limit > l.active_subscribers
    group by 1, 2
),

signals as (
    select
        l.creator_id,
        l.week_ending,
        l.active_subscribers,
        l.active_subscribers_90d_ago,
        n.next_tier_limit,
        coalesce(r.revenue_last_90d, 0) as revenue_last_90d,
        coalesce(r.revenue_prior_90d, 0) as revenue_prior_90d,
        coalesce(r.products_sold_last_90d, 0) as products_sold_last_90d,
        l.active_subscribers_90d_ago > 0
            and l.active_subscribers >= 1.2 * l.active_subscribers_90d_ago as signal_list_growth,
        coalesce(r.revenue_last_90d, 0) > coalesce(r.revenue_prior_90d, 0)
            and coalesce(r.revenue_last_90d, 0) > 0 as signal_revenue_growth,
        n.next_tier_limit is not null
            and l.active_subscribers >= 0.9 * n.next_tier_limit as signal_near_next_tier,
        coalesce(r.products_sold_last_90d, 0) >= 3 as signal_multi_product
    from list_size as l
    left join revenue as r using (creator_id, week_ending)
    left join next_tier as n using (creator_id, week_ending)
)

select
    *,
    cast(signal_list_growth as integer)
        + cast(signal_revenue_growth as integer)
        + cast(signal_near_next_tier as integer)
        + cast(signal_multi_product as integer) as signal_count,
    (cast(signal_list_growth as integer)
        + cast(signal_revenue_growth as integer)
        + cast(signal_near_next_tier as integer)
        + cast(signal_multi_product as integer)) >= 2 as is_flagged
from signals
