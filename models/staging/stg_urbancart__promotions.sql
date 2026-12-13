with source as (

    select * from {{ source('urbancart', 'promotions') }}
    {{ dedupe('upper(trim(promo_code))') }}

),

renamed as (

    select
        upper(trim(promo_code))                                   as promo_code,
        trim(promo_name)                                          as promo_name,
        upper(trim(discount_type))                                as discount_type,   -- PCT | FLAT
        try_to_number(discount_value, 18, 2)                      as discount_value,
        try_to_date(start_date, 'YYYY-MM-DD')                     as start_date,
        try_to_date(end_date, 'YYYY-MM-DD')                       as end_date,
        try_to_number(min_order_value, 18, 2)                     as min_order_value,
        upper(trim(eligible_channel))                             as eligible_channel, -- ALL | ONLINE | STORE | APP
        try_to_number(max_discount_cap, 18, 2)                    as max_discount_cap,
        {{ to_boolean('is_active') }}                             as is_active,
        try_to_timestamp_ntz(_extracted_at)                       as _extracted_at,
        _loaded_at,
        _source_file

    from source

)

select * from renamed
