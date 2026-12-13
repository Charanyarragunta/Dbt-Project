{{
    config(
        materialized='incremental',
        unique_key='return_id',
        incremental_strategy='merge',
        on_schema_change='sync_all_columns'
    )
}}
-- One row per returned line. returns_value is counted for APPROVED returns only and is
-- attributed to the original order date (order_date / order_date_key).
with returns as (

    select * from {{ ref('stg_urbancart__returns') }}

),

lines as (

    select order_line_id, order_id, product_id, order_date, quantity, gross_amount, discount_amount,
           is_valid_line, _changed_at
    from {{ ref('int_order_lines') }}

),

joined as (

    select
        r.*,
        l.order_date,
        l.quantity            as line_quantity,
        l.gross_amount,
        l.discount_amount,
        l.is_valid_line,
        greatest(r._loaded_at, coalesce(l._changed_at, r._loaded_at)) as _changed_at
    from returns as r
    left join lines as l
        on l.order_line_id = r.order_line_id

)

select
    j.return_id,
    j.order_line_id,
    j.order_id,
    {{ key_or_unknown('p.product_key') }}                           as product_key,
    j.return_requested_at_ist::date                                 as return_date,
    j.return_requested_at_ist                                       as return_requested_ts_ist,
    j.order_date,
    coalesce(to_number(to_char(j.order_date, 'YYYYMMDD')), -1)      as order_date_key,
    j.return_reason                                                 as reason,
    j.return_reason_raw,
    j.quantity_returned,
    j.refund_amount,
    iff(j.return_status = 'APPROVED' and j.is_valid_line,
        (j.gross_amount - j.discount_amount) * j.quantity_returned / j.line_quantity,
        0)                                                          as returns_value,
    j.return_status,
    j.return_channel,
    j._changed_at
from joined as j
left join {{ ref('dim_product') }} as p
    on p.product_id = j.product_id
{{ changed_since_last_run('j._changed_at') }}
