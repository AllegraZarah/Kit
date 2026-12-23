-- One row per deal, current state, with whether the creator was flagged
-- in the week the deal was created.
with deals as (
    select
        d.*,
        c.creator_id
    from {{ ref('stg_hubspot__deals') }} as d
    left join {{ ref('stg_hubspot__companies') }} as c using (company_id)
),

flag_at_creation as (
    select
        d.deal_id,
        s.is_flagged,
        s.signal_count,
        row_number() over (partition by d.deal_id order by s.week_ending desc) as rn
    from deals as d
    inner join {{ ref('creator_weekly_signals') }} as s
        on s.creator_id = d.creator_id
        and s.week_ending <= cast(d.created_at as date)
)

select
    d.deal_id,
    d.company_id,
    d.creator_id,
    d.owner_id,
    o.owner_name,
    d.pipeline,
    d.deal_source,
    d.deal_stage as current_stage,
    d.amount_usd,
    d.created_at,
    d.closed_on,
    d.deal_stage in ('closedwon', 'closedlost') as is_closed,
    d.deal_stage = 'closedwon' as is_won,
    date_diff('day', cast(d.created_at as date), d.closed_on) as cycle_days,
    cast(d.created_at as date) >= cast('{{ var("snapshot_start_date") }}' as date) as has_full_history,
    coalesce(f.is_flagged, false) as was_flagged_at_creation,
    f.signal_count as signal_count_at_creation
from deals as d
left join {{ ref('stg_hubspot__owners') }} as o using (owner_id)
left join flag_at_creation as f
    on d.deal_id = f.deal_id
    and f.rn = 1
