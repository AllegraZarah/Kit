-- One row per subscriber. Revenue and clicks are to the as-of date.
with purchases as (
    select
        subscriber_id,
        count(*) as purchase_count,
        sum(net_amount_usd) as net_revenue_usd,
        min(purchased_at) as first_purchased_at
    from {{ ref('int_purchases_net') }}
    group by 1
),

clicks as (
    select
        subscriber_id,
        count(*) filter (where link_type = 'product_page') as product_clicks,
        max(clicked_at) filter (where link_type = 'product_page') as last_product_click_at
    from {{ ref('stg_kit__email_clicks') }}
    group by 1
)

select
    s.subscriber_id,
    s.creator_id,
    s.subscribed_at,
    s.unsubscribed_at,
    s.unsubscribed_at is null as is_active,
    src.first_source_type,
    src.first_source_name,
    src.first_referring_creator_id,
    src.last_source_type,
    src.last_source_name,
    src.entry_count,
    coalesce(p.purchase_count, 0) as purchase_count,
    coalesce(p.net_revenue_usd, 0) as net_revenue_usd,
    p.first_purchased_at,
    date_diff('day', s.subscribed_at, p.first_purchased_at) as days_to_first_purchase,
    p.subscriber_id is not null as has_purchased,
    coalesce(c.product_clicks, 0) as product_clicks,
    c.last_product_click_at
from {{ ref('stg_kit__subscribers') }} as s
left join {{ ref('int_subscriber_sources') }} as src using (subscriber_id)
left join purchases as p using (subscriber_id)
left join clicks as c using (subscriber_id)
