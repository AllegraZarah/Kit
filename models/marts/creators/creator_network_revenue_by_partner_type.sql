-- One row per Creator Network partner type (the partner's niche), across every creator.
-- Shows which kinds of partner send readers who go on to spend.
with partner_rows as (
    select
        p.partner_creator_id,
        pc.niche as partner_niche,
        p.subscribers_sent,
        p.buyers,
        p.net_revenue_usd
    from {{ ref('creator_network_partner_revenue') }} as p
    left join {{ ref('stg_kit__creators') }} as pc
        on p.partner_creator_id = pc.creator_id
)

select
    partner_niche,
    count(*) as partnerships,
    sum(subscribers_sent) as subscribers_sent,
    sum(buyers) as buyers,
    sum(net_revenue_usd) as net_revenue_usd,
    round(sum(net_revenue_usd) / sum(subscribers_sent), 2) as revenue_per_subscriber_usd,
    rank() over (order by sum(net_revenue_usd) / sum(subscribers_sent) desc) as rank_by_revenue_per_subscriber
from partner_rows
group by 1
