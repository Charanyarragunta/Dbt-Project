-- Weekly inventory health by snapshot week x store x category (40 stores x top 400 products).
-- weeks_of_cover = units on hand / average weekly units sold over the 4 weeks before the
-- snapshot (valid lines of valid orders at that store, same products).
with inventory as (

    select i.*, p.category
    from {{ ref('fct_inventory_weekly') }} as i
    inner join {{ ref('dim_product') }} as p on p.product_key = i.product_key

),

weekly_sales as (

    select
        store_key,
        product_key,
        dateadd(day, 1 - dayofweekiso(order_date), order_date) as week_start_date,
        sum(quantity)                                           as units_sold
    from {{ ref('fct_order_lines') }}
    where is_valid_order and channel = 'STORE'
    group by 1, 2, 3

),

sales_last_4_weeks as (

    select
        i.snapshot_date,
        i.store_key,
        i.product_key,
        coalesce(sum(w.units_sold), 0)                          as units_sold_last_4_weeks
    from inventory as i
    left join weekly_sales as w
        on w.store_key = i.store_key
       and w.product_key = i.product_key
       and w.week_start_date between dateadd(week, -4, i.snapshot_date) and dateadd(week, -1, i.snapshot_date)
    group by 1, 2, 3

)

select
    i.snapshot_date                                                 as week_start_date,
    i.store_key,
    s.store_id,
    s.store_name,
    s.region,
    i.category,
    count(distinct i.product_key)                                   as skus_tracked,
    count_if(i.is_stockout)                                         as stockout_skus,
    round(100 * count_if(i.is_stockout) / nullif(count(distinct i.product_key), 0), 2) as stockout_pct,
    count_if(i.is_below_reorder)                                    as below_reorder_skus,
    count_if(i.has_negative_on_hand)                                as negative_stock_skus,
    sum(i.on_hand_qty)                                              as units_on_hand,
    sum(sl.units_sold_last_4_weeks) / 4                             as avg_weekly_units_sold_last_4_weeks,
    round(sum(i.on_hand_qty) / nullif(sum(sl.units_sold_last_4_weeks) / 4, 0), 2) as weeks_of_cover
from inventory as i
inner join {{ ref('dim_store') }} as s on s.store_key = i.store_key
left join sales_last_4_weeks as sl
    on sl.snapshot_date = i.snapshot_date
   and sl.store_key = i.store_key
   and sl.product_key = i.product_key
group by 1, 2, 3, 4, 5, 6
