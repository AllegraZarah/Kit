-- Stage-to-stage conversion for closed deals with full history,
-- split by whether the creator was flagged when the deal was created.
with closed_deals as (
    select
        d.deal_id,
        case when d.was_flagged_at_creation then 'flagged' else 'not_flagged' end as segment,
        d.is_won,
        max(h.stage_order) filter (where h.deal_stage <> 'closedlost') as furthest_stage_order
    from {{ ref('fct_deals') }} as d
    inner join {{ ref('fct_deal_stage_history') }} as h using (deal_id)
    where d.is_closed
        and d.has_full_history
    group by 1, 2, 3
),

segments as (
    select deal_id, segment, furthest_stage_order from closed_deals
    union all
    select deal_id, 'all', furthest_stage_order from closed_deals
),

reached as (
    select
        seg.segment,
        st.deal_stage,
        st.stage_order,
        count(*) filter (where seg.furthest_stage_order >= st.stage_order) as deals_reached
    from segments as seg
    cross join {{ ref('deal_stages') }} as st
    where st.deal_stage <> 'closedlost'
    group by 1, 2, 3
)

select
    segment,
    deal_stage,
    stage_order,
    deals_reached,
    lead(deals_reached) over (partition by segment order by stage_order) as deals_reached_next,
    round(
        lead(deals_reached) over (partition by segment order by stage_order) / nullif(deals_reached, 0),
        4
    ) as conversion_to_next
from reached
