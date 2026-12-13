-- One row per current customer. RFM scores 1-5 use percentile rank among customers with at
-- least one valid order (ties share a score); recency is measured to the latest order date in
-- the data. Segments:
--   Champions   R>=4, F>=4, M>=4
--   Loyal       R>=3, F>=3
--   New         R>=4, F<=2   (or no order yet and signed up within 90 days)
--   At Risk     R<=3, F>=2
--   Hibernating everyone else
with customers as (

    select * from {{ ref('dim_customer') }}
    where is_current and customer_id <> '{{ var("unknown_key") }}'

),

versions as (

    select customer_key, customer_id from {{ ref('dim_customer') }}

),

reference as (

    select max(order_date) as reference_date from {{ ref('fct_orders') }} where is_valid_order

),

orders as (

    select v.customer_id, o.*
    from {{ ref('fct_orders') }} as o
    inner join versions as v on v.customer_key = o.customer_key
    where o.is_valid_order and v.customer_id <> '{{ var("unknown_key") }}'

),

lines as (

    select v.customer_id, p.category, l.channel, l.net_amount, l.quantity, l.returned_qty
    from {{ ref('fct_order_lines') }} as l
    inner join versions as v on v.customer_key = l.customer_key
    inner join {{ ref('dim_product') }} as p on p.product_key = l.product_key
    where l.is_valid_order and v.customer_id <> '{{ var("unknown_key") }}'

),

order_stats as (

    select
        customer_id,
        min(order_date)                     as first_order_date,
        max(order_date)                     as last_order_date,
        count(*)                            as lifetime_orders,
        sum(net_sales)                      as lifetime_net_sales
    from orders
    group by 1

),

line_stats as (

    select
        customer_id,
        sum(quantity)                       as units,
        sum(returned_qty)                   as returned_units
    from lines
    group by 1

),

preferred_channel as (

    select customer_id, channel as preferred_channel
    from orders
    group by 1, 2
    qualify row_number() over (partition by customer_id order by sum(net_sales) desc, count(*) desc, channel) = 1

),

preferred_category as (

    select customer_id, category as preferred_category
    from lines
    group by 1, 2
    qualify row_number() over (partition by customer_id order by sum(net_amount) desc, count(*) desc, category) = 1

),

scored as (

    select
        s.*,
        datediff(day, s.last_order_date, r.reference_date)                                  as days_since_last_order,
        least(5, floor(percent_rank() over (order by datediff(day, s.last_order_date, r.reference_date) desc) * 5) + 1) as recency_score,
        least(5, floor(percent_rank() over (order by s.lifetime_orders) * 5) + 1)          as frequency_score,
        least(5, floor(percent_rank() over (order by s.lifetime_net_sales) * 5) + 1)       as monetary_score
    from order_stats as s
    cross join reference as r

)

select
    c.customer_key,
    c.customer_id,
    c.full_name,
    c.email,
    c.city,
    c.state,
    c.region,
    c.loyalty_tier,
    c.age_band,
    c.signup_date,
    c.merged_customer_ids,
    s.first_order_date,
    s.last_order_date,
    coalesce(s.lifetime_orders, 0)                                  as lifetime_orders,
    round(coalesce(s.lifetime_net_sales, 0), 2)                     as lifetime_net_sales,
    round(s.lifetime_net_sales / nullif(s.lifetime_orders, 0), 2)  as avg_order_value,
    s.days_since_last_order,
    pc.preferred_channel,
    pcat.preferred_category,
    round(100 * ls.returned_units / nullif(ls.units, 0), 2)         as return_rate_pct,
    s.recency_score::int                                            as recency_score,
    s.frequency_score::int                                          as frequency_score,
    s.monetary_score::int                                           as monetary_score,
    case
        when s.customer_id is null
            then iff(datediff(day, c.signup_date, r.reference_date) <= 90, 'New', 'Hibernating')
        when s.recency_score >= 4 and s.frequency_score >= 4 and s.monetary_score >= 4 then 'Champions'
        when s.recency_score >= 3 and s.frequency_score >= 3 then 'Loyal'
        when s.recency_score >= 4 and s.frequency_score <= 2 then 'New'
        when s.recency_score <= 3 and s.frequency_score >= 2 then 'At Risk'
        else 'Hibernating'
    end                                                             as segment
from customers as c
cross join reference as r
left join scored as s on s.customer_id = c.customer_id
left join line_stats as ls on ls.customer_id = c.customer_id
left join preferred_channel as pc on pc.customer_id = c.customer_id
left join preferred_category as pcat on pcat.customer_id = c.customer_id
