-- One row per deal per stage period. The snapshot keeps a new version for
-- any change (owner, amount, stage); consecutive versions in the same stage
-- are collapsed into one period (gaps and islands).
with versions as (
    select
        deal_id,
        deal_stage,
        owner_id,
        dbt_valid_from as valid_from,
        dbt_valid_to as valid_to,
        lag(deal_stage) over (partition by deal_id order by dbt_valid_from) as previous_stage
    from {{ ref('snap_hubspot__deals') }}
),

islands as (
    select
        *,
        sum(case when previous_stage = deal_stage then 0 else 1 end)
            over (partition by deal_id order by valid_from rows unbounded preceding) as stage_period
    from versions
)

select
    deal_id,
    stage_period,
    deal_stage,
    min(valid_from) as entered_stage_at,
    case when count(*) = count(valid_to) then max(valid_to) end as left_stage_at,
    count(distinct owner_id) as owners_in_stage
from islands
group by 1, 2, 3
