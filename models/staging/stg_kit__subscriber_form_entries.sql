select
    entry_id,
    subscriber_id,
    creator_id,
    cast(entered_at as timestamp) as entered_at,
    source_type,
    source_name,
    cast(nullif(cast(referring_creator_id as varchar), '') as integer) as referring_creator_id,
    nullif(cast(utm_source as varchar), '') as utm_source
from {{ source('kit', 'subscriber_form_entries') }}
