select
    subscriber_id,
    creator_id,
    cast(created_at as timestamp) as subscribed_at,
    cast(nullif(cast(unsubscribed_at as varchar), '') as timestamp) as unsubscribed_at
from {{ source('kit', 'subscribers') }}
