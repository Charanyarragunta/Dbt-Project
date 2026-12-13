-- Net sales by IST order date x channel x store x category (valid lines of valid orders).
-- Valid orders that have no valid line appear under category 'No valid lines' with zero sales,
-- so order counts reconcile with Finance. AOV = net sales / valid orders in the row.
-- An order spanning several categories counts once in each category row.
with lines as (

    select
        f.order_date,
        f.date_key,
        f.channel,
        f.store_key,
        p.category,
        f.order_id,
        f.quantity,
        f.gross_amount,
        f.discount_amount,
        f.net_amount,
        f.returns_value
    from {{ ref('fct_order_lines') }} as f
    inner join {{ ref('dim_product') }} as p
        on p.product_key = f.product_key
    where f.is_valid_order

),

orders_without_lines as (

    select order_date, date_key, channel, store_key, 'No valid lines' as category, order_id,
           0 as quantity, 0 as gross_amount, 0 as discount_amount, 0 as net_amount, 0 as returns_value
    from {{ ref('fct_orders') }}
    where is_valid_order and item_count = 0

),

daily as (

    select
        order_date,
        date_key,
        channel,
        store_key,
        category,
        count(distinct order_id)            as orders,
        sum(quantity)                       as units,
        sum(gross_amount)                   as gross_sales,
        sum(discount_amount)                as discounts,
        sum(net_amount)                     as net_sales,
        sum(returns_value)                  as returns_value
    from (select * from lines union all select * from orders_without_lines)
    group by 1, 2, 3, 4, 5

)

select
    d.order_date,
    d.date_key,
    d.channel,
    d.store_key,
    s.store_id,
    s.store_name,
    s.region,
    d.category,
    d.orders,
    d.units,
    round(d.gross_sales, 2)                                         as gross_sales,
    round(d.discounts, 2)                                           as discounts,
    round(d.net_sales, 2)                                           as net_sales,
    round(d.returns_value, 2)                                       as returns_value,
    round(d.net_sales - d.returns_value, 2)                         as net_sales_after_returns,
    round(d.net_sales / nullif(d.orders, 0), 2)                     as avg_order_value,
    round(ly.net_sales, 2)                                          as net_sales_same_day_last_year
from daily as d
inner join {{ ref('dim_store') }} as s
    on s.store_key = d.store_key
left join daily as ly
    on ly.order_date = dateadd(year, -1, d.order_date)
   and ly.channel = d.channel
   and ly.store_key = d.store_key
   and ly.category = d.category
