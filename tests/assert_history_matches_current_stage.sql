-- The open stage period in the history must match the deal's current stage in HubSpot.
select d.deal_id, d.current_stage, h.deal_stage as history_stage
from {{ ref('fct_deals') }} as d
inner join {{ ref('fct_deal_stage_history') }} as h
    on d.deal_id = h.deal_id
    and h.is_current_stage
where d.current_stage <> h.deal_stage
