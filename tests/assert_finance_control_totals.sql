-- Acceptance: our numbers must match Finance's control totals to the rupee.
-- Rows for the current load state are checked ('after_delta' once any delta file is in RAW).
-- Returns one row per period/measure that differs by more than 0.005.
with load_state as (

    select iff(count(*) > 0, 'after_delta', 'initial') as load_state
    from {{ source('urbancart', 'sales_orders') }}
    where _source_file like 'delta%'

),

expected as (

    select c.*
    from {{ ref('finance_control_totals') }} as c
    inner join load_state as s on s.load_state = c.load_state

),

lines as (

    select e.period, sum(f.gross_amount) as gross_sales, sum(f.discount_amount) as discounts,
           sum(f.net_amount) as net_sales, sum(f.returns_value) as returns_value
    from expected as e
    left join {{ ref('fct_order_lines') }} as f
        on f.order_date between e.start_date and e.end_date and f.is_valid_order
    group by 1

),

orders as (

    select e.period, count(o.order_id) as valid_orders
    from expected as e
    left join {{ ref('fct_orders') }} as o
        on o.order_date between e.start_date and e.end_date and o.is_valid_order
    group by 1

),

actual as (

    select l.period, o.valid_orders, l.gross_sales, l.discounts, l.net_sales, l.returns_value,
           l.net_sales - l.returns_value as net_sales_after_returns
    from lines as l inner join orders as o on o.period = l.period

),

compared as (

    select e.period, 'valid_orders' as measure, e.valid_orders as expected, a.valid_orders as actual from expected e join actual a using (period)
    union all select e.period, 'gross_sales', e.gross_sales, a.gross_sales from expected e join actual a using (period)
    union all select e.period, 'discounts', e.discounts, a.discounts from expected e join actual a using (period)
    union all select e.period, 'net_sales', e.net_sales, a.net_sales from expected e join actual a using (period)
    union all select e.period, 'returns_value', e.returns_value, a.returns_value from expected e join actual a using (period)
    union all select e.period, 'net_sales_after_returns', e.net_sales_after_returns, a.net_sales_after_returns from expected e join actual a using (period)

)

select *, actual - expected as difference
from compared
where abs(coalesce(actual, 0) - expected) > 0.005
