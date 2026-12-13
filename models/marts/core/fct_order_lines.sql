{{
    config(
        materialized='incremental',
        unique_key='order_line_id',
        incremental_strategy='merge',
        on_schema_change='sync_all_columns'
    )
}}
-- One row per valid order line (quantity > 0). Lines of cancelled / RTO orders stay in with
-- is_valid_order = false. Rejected lines are in int_order_lines_rejected.
with lines as (

    select * from {{ ref('int_order_lines') }}
    where is_valid_line
    {%- if is_incremental() %}
      and _changed_at > (select coalesce(max(_changed_at), '1900-01-01'::timestamp_ntz) from {{ this }})
    {%- endif %}

)

select
    l.order_line_id,
    l.order_id,
    l.line_number,
    coalesce(to_number(to_char(l.order_date, 'YYYYMMDD')), -1)      as date_key,
    l.order_date,
    {{ key_or_unknown('c.customer_key') }}                          as customer_key,
    {{ key_or_unknown('p.product_key') }}                           as product_key,
    {{ key_or_unknown('s.store_key') }}                             as store_key,
    iff(l.promo_code is null, null, {{ key_or_unknown('pr.promo_key') }}) as promo_key,
    l.channel,
    l.quantity,
    l.unit_price,
    l.gross_amount,
    l.discount_amount,
    l.net_amount,
    l.tax_amount,
    l.line_total,
    l.returned_qty,
    l.returns_value,
    l.net_amount - l.returns_value                                  as net_amount_after_returns,
    l.is_valid_order,
    l.order_status,
    l._changed_at
from lines as l
left join {{ ref('dim_customer') }} as c
    on c.customer_id = l.customer_id
   and l.ordered_at_ist >= c.valid_from and l.ordered_at_ist < c.valid_to
left join {{ ref('dim_product') }} as p
    on p.product_id = l.product_id
left join {{ ref('dim_store') }} as s
    on s.store_id = l.store_id
left join {{ ref('dim_promotion') }} as pr
    on pr.promo_code = l.promo_code
