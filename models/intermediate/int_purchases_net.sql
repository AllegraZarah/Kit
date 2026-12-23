-- Purchases with refunds netted off. One row per purchase.
with refunds as (
    select
        purchase_id,
        sum(refund_amount_usd) as refund_amount_usd,
        min(refunded_at) as first_refunded_at
    from {{ ref('stg_kit__refunds') }}
    group by 1
)

select
    p.purchase_id,
    p.subscriber_id,
    p.creator_id,
    p.product_id,
    p.purchased_at,
    p.gross_amount_usd,
    coalesce(r.refund_amount_usd, 0) as refund_amount_usd,
    p.gross_amount_usd - coalesce(r.refund_amount_usd, 0) as net_amount_usd,
    r.first_refunded_at as refunded_at,
    r.purchase_id is not null as is_refunded
from {{ ref('stg_kit__purchases') }} as p
left join refunds as r using (purchase_id)
