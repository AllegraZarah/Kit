select
    owner_id,
    owner_name
from {{ source('hubspot', 'owners') }}
