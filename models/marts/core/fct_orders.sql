{{
    config(
        materialized='incremental',
        unique_key='order_id',
        incremental_strategy='merge',
        on_schema_change='sync_all_columns'
    )
}}
-- One row per order in its current status. Revenue measures are the sum of valid lines;
-- header_total is informational (is_header_total_mismatch flags disagreement).
with orders as (

    select * from {{ ref('int_orders') }}
    {{ changed_since_last_run() }}

)

select
    o.order_id,
    o.order_date,
    coalesce(to_number(to_char(o.order_date, 'YYYYMMDD')), -1)      as date_key,
    o.ordered_at_ist                                                as order_ts_ist,
    {{ key_or_unknown('c.customer_key') }}                          as customer_key,
    {{ key_or_unknown('s.store_key') }}                             as store_key,
    o.channel,
    o.device_type,
    o.order_status,
    o.is_valid_order,
    o.is_fulfilled,
    iff(o.promo_code is null, null, {{ key_or_unknown('pr.promo_key') }}) as promo_key,
    o.promo_code,
    o.item_count,
    o.units,
    o.gross_sales,
    o.discounts,
    o.net_sales,
    o.tax,
    o.shipping_fee,
    o.header_total,
    o.is_header_total_mismatch,
    o.is_first_order,
    o.source_customer_id is null                                    as is_walk_in_or_guest,
    o.has_unknown_customer,
    o._changed_at
from orders as o
left join {{ ref('dim_customer') }} as c
    on c.customer_id = o.customer_id
   and o.ordered_at_ist >= c.valid_from and o.ordered_at_ist < c.valid_to
left join {{ ref('dim_store') }} as s
    on s.store_id = o.store_id
left join {{ ref('dim_promotion') }} as pr
    on pr.promo_code = o.promo_code
