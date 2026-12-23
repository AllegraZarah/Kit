select
    click_id,
    subscriber_id,
    creator_id,
    cast(clicked_at as timestamp) as clicked_at,
    link_type,
    cast(nullif(cast(product_id as varchar), '') as integer) as product_id
from {{ source('kit', 'email_clicks') }}
