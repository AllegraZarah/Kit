-- One row per creator, sign-up source and reporting window.
-- Revenue is net of refunds and credited to the source the subscriber joined through.
-- Revenue per subscriber = net revenue earned in the window
--   / subscribers from that source who were on the list at any point in the window.
with windows as (
    select * from (values
        ('all_time', null),
        ('last_30_days', 30),
        ('last_90_days', 90),
        ('last_365_days', 365)
    ) as w(window_name, window_days)
),

bounds as (
    select
        window_name,
        case
            when window_days is null then cast('1900-01-01' as date)
            else cast('{{ var("as_of_date") }}' as date) - cast(window_days as integer) + 1
        end as window_start,
        cast('{{ var("as_of_date") }}' as date) as window_end
    from windows
),

subscribers as (
    select
        b.window_name,
        s.creator_id,
        s.first_source_name as source_name,
        count(*) as subscribers_in_window,
        count(*) filter (where cast(s.subscribed_at as date) >= b.window_start) as new_subscribers
    from {{ ref('dim_subscribers') }} as s
    inner join bounds as b
        on cast(s.subscribed_at as date) <= b.window_end
        and (s.unsubscribed_at is null or cast(s.unsubscribed_at as date) >= b.window_start)
    group by 1, 2, 3
),

revenue as (
    select
        b.window_name,
        p.creator_id,
        s.first_source_name as source_name,
        count(distinct p.subscriber_id) as buyers,
        sum(p.net_amount_usd) as net_revenue_usd
    from {{ ref('fct_purchases') }} as p
    inner join {{ ref('dim_subscribers') }} as s using (subscriber_id)
    inner join bounds as b
        on p.purchased_on between b.window_start and b.window_end
    group by 1, 2, 3
)

select
    s.window_name,
    s.creator_id,
    s.source_name,
    s.subscribers_in_window,
    s.new_subscribers,
    coalesce(r.buyers, 0) as buyers,
    coalesce(r.net_revenue_usd, 0) as net_revenue_usd,
    round(coalesce(r.net_revenue_usd, 0) / s.subscribers_in_window, 2) as revenue_per_subscriber_usd,
    round(coalesce(r.buyers, 0) / s.subscribers_in_window, 4) as buyer_rate
from subscribers as s
left join revenue as r using (window_name, creator_id, source_name)
