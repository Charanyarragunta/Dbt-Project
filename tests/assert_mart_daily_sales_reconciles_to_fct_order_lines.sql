-- Reconciliation: net sales in mart_daily_sales equal the sum in fct_order_lines for the same
-- date, channel and store (valid orders). Returns the slices that differ by more than 0.01.
with mart as (

    select order_date, channel, store_key, sum(net_sales) as net_sales
    from {{ ref('mart_daily_sales') }}
    group by 1, 2, 3

),

facts as (

    select order_date, channel, store_key, sum(net_amount) as net_sales
    from {{ ref('fct_order_lines') }}
    where is_valid_order
    group by 1, 2, 3

)

select
    coalesce(m.order_date, f.order_date) as order_date,
    coalesce(m.channel, f.channel)       as channel,
    coalesce(m.store_key, f.store_key)   as store_key,
    m.net_sales                          as mart_net_sales,
    f.net_sales                          as fact_net_sales
from mart as m
full outer join facts as f
    on f.order_date = m.order_date and f.channel = m.channel and f.store_key = m.store_key
where abs(coalesce(m.net_sales, 0) - coalesce(f.net_sales, 0)) > 0.01
