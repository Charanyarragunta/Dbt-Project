-- Every order line with its order context, money measures and approved returns.
-- Money (business rules): gross = quantity x unit_price; net = gross - discount;
-- returns_value = (gross - discount) x approved quantity returned / quantity.
with lines as (

    select * from {{ ref('stg_urbancart__sales_order_lines') }}

),

orders as (

    select * from {{ ref('int_orders') }}

),

returns as (

    select * from {{ ref('int_returns_by_line') }}

)

select
    l.order_line_id,
    l.order_id,
    l.line_number,
    l.product_id,
    o.customer_id,
    o.store_id,
    o.channel,
    o.promo_code,
    o.order_date,
    o.ordered_at_ist,
    o.order_status,
    o.is_valid_order,
    l.is_valid_line,
    l.quantity,
    l.unit_price,
    l.quantity * l.unit_price                                                    as gross_amount,
    l.discount_amount,
    l.quantity * l.unit_price - l.discount_amount                                as net_amount,
    l.tax_rate,
    l.tax_amount,
    l.line_total,
    coalesce(r.approved_quantity_returned, 0)                                    as returned_qty,
    iff(
        l.is_valid_line,
        (l.quantity * l.unit_price - l.discount_amount)
            * coalesce(r.approved_quantity_returned, 0) / l.quantity,
        0
    )                                                                            as returns_value,
    greatest(l._loaded_at, o._changed_at, coalesce(r._loaded_at, l._loaded_at)) as _changed_at
from lines as l
inner join orders as o
    on o.order_id = l.order_id
left join returns as r
    on r.order_line_id = l.order_line_id
