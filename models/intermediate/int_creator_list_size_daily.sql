-- Active subscribers per creator per day, from sign-ups and unsubscribes.
with changes as (
    select creator_id, cast(subscribed_at as date) as change_on, 1 as delta
    from {{ ref('stg_kit__subscribers') }}
    union all
    select creator_id, cast(unsubscribed_at as date), -1
    from {{ ref('stg_kit__subscribers') }}
    where unsubscribed_at is not null
),

daily as (
    select creator_id, change_on, sum(delta) as net_change
    from changes
    group by 1, 2
),

spine as (
    select c.creator_id, cast(d.day as date) as list_on
    from {{ ref('stg_kit__creators') }} as c
    cross join generate_series(
        cast('2025-01-01' as date),
        cast('{{ var("as_of_date") }}' as date),
        interval 1 day
    ) as d(day)
)

select
    s.creator_id,
    s.list_on,
    sum(coalesce(d.net_change, 0)) over (
        partition by s.creator_id order by s.list_on
        rows between unbounded preceding and current row
    ) as active_subscribers
from spine as s
left join daily as d
    on s.creator_id = d.creator_id
    and s.list_on = d.change_on
