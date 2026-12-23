{#
    Keeps the history that HubSpot overwrites.

    In production this runs once a day after the deals extract lands, with no
    extract_date var, so it reads the newest copy. For the sample data,
    scripts/replay_snapshots.py runs it once per extract day to rebuild history.

    Strategy: timestamp on hs_lastmodifieddate, so dbt_valid_from is the time the
    change happened in HubSpot, not the time the job ran. Tradeoff: HubSpot bumps
    hs_lastmodifieddate on any property edit, so this keeps versions for changes
    we do not model. A check strategy on stage, owner and amount avoids that but
    dates every change to the run time. Downstream models collapse versions into
    stage periods, so the extra versions are harmless here.
#}
{% snapshot snap_hubspot__deals %}

{{
    config(
        unique_key='deal_id',
        strategy='timestamp',
        updated_at='last_modified_at',
        hard_deletes='invalidate',
    )
}}

select
    deal_id,
    company_id,
    hubspot_owner_id as owner_id,
    pipeline,
    dealstage as deal_stage,
    cast(amount as decimal(12, 2)) as amount_usd,
    deal_source,
    cast(createdate as timestamp) as created_at,
    cast(nullif(cast(closedate as varchar), '') as date) as closed_on,
    cast(hs_lastmodifieddate as timestamp) as last_modified_at
from {{ source('hubspot', 'deals_daily_extract') }}
where extracted_on = (
    {% if var('extract_date', none) %}
    cast('{{ var("extract_date") }}' as date)
    {% else %}
    (select max(extracted_on) from {{ source('hubspot', 'deals_daily_extract') }})
    {% endif %}
)

{% endsnapshot %}
