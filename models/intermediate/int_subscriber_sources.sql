-- One row per subscriber with the source they joined through (first entry)
-- and the source they most recently came back through (last entry).
-- Revenue is credited to the first source; the last is kept for comparison.
with ranked as (
    select
        *,
        row_number() over (partition by subscriber_id order by entered_at, entry_id) as first_rank,
        row_number() over (partition by subscriber_id order by entered_at desc, entry_id desc) as last_rank,
        count(*) over (partition by subscriber_id) as entry_count
    from {{ ref('stg_kit__subscriber_form_entries') }}
)

select
    f.subscriber_id,
    f.source_type as first_source_type,
    f.source_name as first_source_name,
    f.referring_creator_id as first_referring_creator_id,
    f.utm_source as first_utm_source,
    l.source_type as last_source_type,
    l.source_name as last_source_name,
    f.entry_count
from ranked as f
inner join ranked as l
    on f.subscriber_id = l.subscriber_id
    and l.last_rank = 1
where f.first_rank = 1
