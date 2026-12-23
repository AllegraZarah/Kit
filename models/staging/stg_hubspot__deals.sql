-- Current state of each deal: the latest daily extract.
with latest as (
    select max(extracted_on) as extracted_on
    from {{ source('hubspot', 'deals_daily_extract') }}
)

select
    d.deal_id,
    d.company_id,
    d.hubspot_owner_id as owner_id,
    d.pipeline,
    d.dealstage as deal_stage,
    cast(d.amount as decimal(12, 2)) as amount_usd,
    d.deal_source,
    cast(d.createdate as timestamp) as created_at,
    cast(nullif(cast(d.closedate as varchar), '') as date) as closed_on,
    cast(d.hs_lastmodifieddate as timestamp) as last_modified_at
from {{ source('hubspot', 'deals_daily_extract') }} as d
inner join latest using (extracted_on)
