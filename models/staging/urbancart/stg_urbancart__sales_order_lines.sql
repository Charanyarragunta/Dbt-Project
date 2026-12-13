with source as (

    -- exact duplicate rows (re-sent extracts) collapse to one row per order_line_id
    select * from {{ source('urbancart', 'sales_order_lines') }}
    {{ dedupe('order_line_id', 'try_to_timestamp_ntz(_extracted_at) desc') }}

),

renamed as (

    select
        order_line_id,
        order_id,
        try_to_number(line_number)                                as line_number,
        product_id,
        try_to_number(quantity)                                   as quantity,
        try_to_number(unit_price, 18, 2)                          as unit_price,
        try_to_number(discount_amount, 18, 2)                     as discount_amount,
        try_to_number(tax_rate, 6, 4)                             as tax_rate,
        try_to_number(tax_amount, 18, 2)                          as tax_amount,
        try_to_number(line_total, 18, 2)                          as line_total,
        -- business rule: a valid line has quantity > 0; invalid lines are routed to int_order_lines_rejected
        coalesce(try_to_number(quantity) > 0, false)              as is_valid_line,
        try_to_timestamp_ntz(_extracted_at)                       as _extracted_at,
        _loaded_at,
        _source_file

    from source

)

select * from renamed
