-- One row per creator and Creator Network partner who sent them subscribers.
-- Ranks partners by the revenue their readers bring, not by sign-ups.
select
    s.creator_id,
    s.first_referring_creator_id as partner_creator_id,
    pc.creator_name as partner_name,
    count(*) as subscribers_sent,
    count(*) filter (where s.has_purchased) as buyers,
    sum(s.net_revenue_usd) as net_revenue_usd,
    round(sum(s.net_revenue_usd) / count(*), 2) as revenue_per_subscriber_usd,
    rank() over (partition by s.creator_id order by count(*) desc) as rank_by_sign_ups,
    rank() over (partition by s.creator_id order by sum(s.net_revenue_usd) desc) as rank_by_revenue
from {{ ref('dim_subscribers') }} as s
left join {{ ref('stg_kit__creators') }} as pc
    on s.first_referring_creator_id = pc.creator_id
where s.first_source_type = 'creator_network'
group by 1, 2, 3
