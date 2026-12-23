select
    creator_id,
    creator_name,
    niche,
    cast(joined_kit_at as date) as joined_kit_on,
    plan_name
from {{ source('kit', 'creators') }}
