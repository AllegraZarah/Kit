-- Win rate, deal size, cycle length and pipeline velocity, by segment.
-- Pipeline velocity = open deals x win rate x average won deal size / average cycle days.
with base as (
    select
        *,
        case when was_flagged_at_creation then 'flagged' else 'not_flagged' end as segment
    from {{ ref('fct_deals') }}
    where has_full_history
),

segmented as (
    select * from base
    union all
    select * replace ('all' as segment) from base
),

summary as (
    select
        segment,
        count(*) filter (where not is_closed) as open_deals,
        count(*) filter (where is_closed) as closed_deals,
        count(*) filter (where is_won) as won_deals,
        count(*) filter (where is_won) / nullif(count(*) filter (where is_closed), 0) as win_rate,
        avg(amount_usd) filter (where is_won) as avg_won_amount_usd,
        avg(cycle_days) filter (where is_won) as avg_won_cycle_days
    from segmented
    group by 1
)

select
    segment,
    open_deals,
    closed_deals,
    won_deals,
    round(win_rate, 4) as win_rate,
    round(avg_won_amount_usd, 2) as avg_won_amount_usd,
    round(avg_won_cycle_days, 1) as avg_won_cycle_days,
    round(open_deals * win_rate * avg_won_amount_usd / nullif(avg_won_cycle_days, 0), 2) as pipeline_velocity_usd_per_day
from summary
