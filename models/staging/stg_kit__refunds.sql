select
    refund_id,
    purchase_id,
    cast(refunded_at as timestamp) as refunded_at,
    cast(amount as decimal(12, 2)) as refund_amount_usd
from {{ source('kit', 'refunds') }}
