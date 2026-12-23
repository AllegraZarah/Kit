select
    product_id,
    creator_id,
    product_type,
    product_name,
    cast(price_usd as decimal(12, 2)) as price_usd,
    cast(created_at as date) as created_on
from {{ source('kit', 'products') }}
