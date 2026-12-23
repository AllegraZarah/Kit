-- One row per purchase, net of refunds.
select
    p.purchase_id,
    p.subscriber_id,
    p.creator_id,
    p.product_id,
    pr.product_type,
    p.purchased_at,
    cast(p.purchased_at as date) as purchased_on,
    p.gross_amount_usd,
    p.refund_amount_usd,
    p.net_amount_usd,
    p.is_refunded
from {{ ref('int_purchases_net') }} as p
left join {{ ref('stg_kit__products') }} as pr using (product_id)
