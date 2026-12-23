select
    purchase_id,
    subscriber_id,
    creator_id,
    product_id,
    cast(purchased_at as timestamp) as purchased_at,
    cast(amount as decimal(12, 2)) as gross_amount_usd,
    currency
from {{ source('kit', 'purchases') }}
