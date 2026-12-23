-- Creators flagged in the latest week who have no open deal: who Sales could call this week.
with latest as (
    select max(week_ending) as week_ending from {{ ref('creator_weekly_signals') }}
),

open_deals as (
    select creator_id, count(*) as open_deals
    from {{ ref('fct_deals') }}
    where not is_closed
    group by 1
)

select
    s.creator_id,
    c.creator_name,
    c.niche,
    c.plan_name,
    s.week_ending,
    s.active_subscribers,
    s.next_tier_limit,
    s.revenue_last_90d,
    s.revenue_prior_90d,
    s.products_sold_last_90d,
    s.signal_count,
    concat_ws(', ',
        case when s.signal_list_growth then 'list up 20%+ in 90 days' end,
        case when s.signal_revenue_growth then 'product revenue up on prior 90 days' end,
        case when s.signal_near_next_tier then 'within 10% of next plan tier' end,
        case when s.signal_multi_product then 'selling 3+ products' end
    ) as reasons,
    coalesce(o.open_deals, 0) as open_deals
from {{ ref('creator_weekly_signals') }} as s
inner join latest using (week_ending)
left join {{ ref('stg_kit__creators') }} as c using (creator_id)
left join open_deals as o using (creator_id)
where s.is_flagged
    and coalesce(o.open_deals, 0) = 0
