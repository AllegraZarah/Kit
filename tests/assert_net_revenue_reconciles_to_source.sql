-- Net revenue in the fact table must equal gross purchases minus refunds in the raw data.
with fact as (
    select sum(net_amount_usd) as net from {{ ref('fct_purchases') }}
),

source as (
    select
        (select sum(gross_amount_usd) from {{ ref('stg_kit__purchases') }})
        - (select sum(refund_amount_usd) from {{ ref('stg_kit__refunds') }}) as net
)

select fact.net as fact_net, source.net as source_net
from fact cross join source
where abs(fact.net - source.net) > 0.01
