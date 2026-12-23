-- Engaged readers who have never bought: active subscribers with at least one
-- product page click in the last 365 days and no purchase. One row per subscriber,
-- with a suggested next step for the creator.
with product_clicks as (
    select
        c.subscriber_id,
        c.product_id,
        count(*) filter (where c.clicked_at >= cast('{{ var("as_of_date") }}' as date) - 29) as clicks_30d,
        count(*) filter (where c.clicked_at >= cast('{{ var("as_of_date") }}' as date) - 89) as clicks_90d,
        count(*) as clicks_365d,
        max(c.clicked_at) as last_clicked_at
    from {{ ref('stg_kit__email_clicks') }} as c
    where c.link_type = 'product_page'
        and c.clicked_at >= cast('{{ var("as_of_date") }}' as date) - 364
    group by 1, 2
),

top_product as (
    select
        *,
        sum(clicks_30d) over (partition by subscriber_id) as total_clicks_30d,
        sum(clicks_90d) over (partition by subscriber_id) as total_clicks_90d,
        sum(clicks_365d) over (partition by subscriber_id) as total_clicks_365d,
        max(last_clicked_at) over (partition by subscriber_id) as last_product_click_at,
        row_number() over (
            partition by subscriber_id
            order by clicks_30d desc, clicks_90d desc, clicks_365d desc, last_clicked_at desc
        ) as product_rank
    from product_clicks
)

select
    s.creator_id,
    s.subscriber_id,
    s.first_source_name,
    t.product_id as most_clicked_product_id,
    pr.product_name as most_clicked_product,
    t.clicks_30d as most_clicked_product_clicks_30d,
    t.total_clicks_30d as product_clicks_30d,
    t.total_clicks_90d as product_clicks_90d,
    t.total_clicks_365d as product_clicks_365d,
    t.last_product_click_at,
    case
        when t.clicks_30d >= 2 then 'Send a direct offer for ' || pr.product_name
        when t.total_clicks_30d >= 1 then 'Include in the next launch email for ' || pr.product_name
        when t.total_clicks_90d >= 1 then 'Send a customer story about ' || pr.product_name
        else 'Re-engage with free content before selling'
    end as next_step,
    case
        when t.clicks_30d >= 2 then 1
        when t.total_clicks_30d >= 1 then 2
        when t.total_clicks_90d >= 1 then 3
        else 4
    end as priority
from {{ ref('dim_subscribers') }} as s
inner join top_product as t
    on s.subscriber_id = t.subscriber_id
    and t.product_rank = 1
left join {{ ref('stg_kit__products') }} as pr
    on t.product_id = pr.product_id
where s.is_active
    and not s.has_purchased
