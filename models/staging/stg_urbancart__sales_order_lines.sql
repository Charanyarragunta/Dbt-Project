with source as (

    select * from {{ source('urbancart', 'sales_order_lines') }}
    {{ dedupe('order_line_id') }}

),

typed as (

    select
        order_line_id,
        order_id,
        try_to_number(line_number)                                as line_number,
        product_id,
        try_to_number(quantity)                                   as quantity_raw,
        try_to_number(unit_price, 18, 2)                          as unit_price,
        try_to_number(discount_amount, 18, 2)                     as discount_amount,
        try_to_number(tax_rate, 6, 4)                             as tax_rate,
        try_to_number(tax_amount, 18, 2)                          as tax_amount,
        try_to_number(line_total, 18, 2)                          as line_total,
        try_to_timestamp_ntz(_extracted_at)                       as _extracted_at,
        _loaded_at,
        _source_file

    from source

)

select
    order_line_id,
    order_id,
    line_number,
    product_id,
    -- Some source rows carry quantity 0 or negative while line_total is correct.
    -- line_total = quantity x unit_price - discount_amount + tax_amount, so the true quantity is recoverable.
    case
        when quantity_raw > 0 then quantity_raw
        else round((line_total - tax_amount + discount_amount) / nullif(unit_price, 0))
    end::number                                                   as quantity,
    quantity_raw,
    quantity_raw <= 0                                             as is_quantity_corrected,
    unit_price,
    discount_amount,
    tax_rate,
    tax_amount,
    line_total,
    _extracted_at,
    _loaded_at,
    _source_file
from typed
