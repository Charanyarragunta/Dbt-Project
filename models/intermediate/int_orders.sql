-- Current state of every order (latest change record, from staging) with business flags,
-- the surviving customer and totals summed from its valid lines (the order revenue source).
with orders as (

    select * from {{ ref('stg_urbancart__sales_orders') }}

),

lines as (

    select * from {{ ref('stg_urbancart__sales_order_lines') }}

),

line_totals as (

    select
        order_id,
        count_if(is_valid_line)                                                  as item_count,
        sum(iff(is_valid_line, quantity, 0))                                     as units,
        sum(iff(is_valid_line, quantity * unit_price, 0))                        as gross_sales,
        sum(iff(is_valid_line, discount_amount, 0))                              as discounts,
        sum(iff(is_valid_line, tax_amount, 0))                                   as tax,
        sum(line_total)                                                          as all_lines_total,
        count(*)                                                                 as source_line_count,
        max(_loaded_at)                                                          as _lines_loaded_at
    from lines
    group by 1

),

customer_map as (

    select * from {{ ref('int_customer_id_map') }}

),

joined as (

    select
        o.order_id,
        o.customer_id                                                            as source_customer_id,
        m.customer_id                                                            as customer_id,       -- surviving id; NULL = walk-in / guest / not in CRM
        o.customer_id is not null and m.customer_id is null                      as has_unknown_customer,
        o.ordered_at_utc,
        o.ordered_at_ist,
        o.order_date_ist                                                         as order_date,
        o.channel,
        coalesce(o.store_id, o.channel)                                          as store_id,          -- WEB / APP rows in dim_store
        o.device_type,
        o.order_status,
        o.order_status not in ('CANCELLED', 'RTO')                               as is_valid_order,
        o.order_status in ('COMPLETED', 'DELIVERED')                             as is_fulfilled,
        o.promo_code,
        o.currency,
        coalesce(l.item_count, 0)                                                as item_count,
        coalesce(l.units, 0)                                                     as units,
        coalesce(l.gross_sales, 0)                                               as gross_sales,
        coalesce(l.discounts, 0)                                                 as discounts,
        coalesce(l.gross_sales, 0) - coalesce(l.discounts, 0)                    as net_sales,
        coalesce(l.tax, 0)                                                       as tax,
        o.shipping_fee,
        o.order_total                                                            as header_total,
        -- header should equal sum of all line totals (incl. GST) + shipping; informational only
        abs(o.order_total - (coalesce(l.all_lines_total, 0) + o.shipping_fee)) > 0.05
                                                                                 as is_header_total_mismatch,
        coalesce(l.source_line_count, 0)                                         as source_line_count,
        greatest(o._loaded_at, coalesce(l._lines_loaded_at, o._loaded_at))       as _changed_at
    from orders as o
    left join line_totals as l
        on l.order_id = o.order_id
    left join customer_map as m
        on m.source_customer_id = o.customer_id

)

select
    *,
    -- first valid order of the (merged) customer
    is_valid_order
        and customer_id is not null
        and row_number() over (
            partition by customer_id, is_valid_order
            order by ordered_at_utc, order_id
        ) = 1                                                                    as is_first_order
from joined
