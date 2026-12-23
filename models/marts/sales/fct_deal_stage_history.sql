-- One row per deal per stage period, from the snapshot.
select
    p.deal_id,
    p.stage_period,
    p.deal_stage,
    s.stage_order,
    p.entered_stage_at,
    p.left_stage_at,
    case
        when s.stage_order between 1 and 4
        then date_diff('day', p.entered_stage_at, coalesce(p.left_stage_at, cast('{{ var("as_of_date") }}' as timestamp)))
    end as days_in_stage,
    p.left_stage_at is null as is_current_stage,
    p.owners_in_stage
from {{ ref('int_deal_stage_periods') }} as p
left join {{ ref('deal_stages') }} as s using (deal_stage)
