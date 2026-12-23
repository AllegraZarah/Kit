-- A deal can only be in one stage at a time.
select a.deal_id, a.stage_period, b.stage_period as overlapping_period
from {{ ref('fct_deal_stage_history') }} as a
inner join {{ ref('fct_deal_stage_history') }} as b
    on a.deal_id = b.deal_id
    and a.stage_period < b.stage_period
    and b.entered_stage_at < coalesce(a.left_stage_at, cast('9999-12-31' as timestamp))
    and a.entered_stage_at < coalesce(b.left_stage_at, cast('9999-12-31' as timestamp))
