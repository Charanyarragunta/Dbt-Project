with source as (

    select * from {{ source('urbancart', 'sales_orders') }}
    {{ dedupe('order_id', 'try_to_timestamp_ntz(updated_at) desc, try_to_timestamp_ntz(_extracted_at) desc') }}

),

typed as (

    select
        *,
        upper(trim(channel)) as channel_clean,
        -- STORE orders: IST local time without offset; WEB/APP orders: UTC ISO-8601 with 'Z'
        case
            when upper(trim(channel)) = 'STORE'
                then convert_timezone('Asia/Kolkata', 'UTC', try_to_timestamp_ntz(order_ts, 'YYYY-MM-DD HH24:MI:SS'))
            else convert_timezone('UTC', try_to_timestamp_tz(order_ts))::timestamp_ntz
        end as ordered_at_utc_calc

    from source

),

renamed as (

    select
        order_id,
        customer_id,
        customer_id is null                                       as is_guest_order,
        ordered_at_utc_calc                                       as ordered_at_utc,
        convert_timezone('UTC', 'Asia/Kolkata', ordered_at_utc_calc) as ordered_at_ist,
        convert_timezone('UTC', 'Asia/Kolkata', ordered_at_utc_calc)::date as order_date_ist,
        channel_clean                                             as channel,          -- STORE | WEB | APP
        nullif(upper(trim(store_id)), 'ONLINE')                   as store_id,         -- 'ONLINE' placeholder -> NULL
        lower(trim(device_type))                                  as device_type,
        upper(trim(order_status))                                 as order_status,
        nullif(upper(trim(promo_code)), '')                       as promo_code,
        upper(trim(currency))                                     as currency,
        try_to_number(shipping_fee, 18, 2)                        as shipping_fee,
        try_to_number(order_total, 18, 2)                         as order_total,
        try_to_timestamp_ntz(updated_at)                          as updated_at,
        try_to_timestamp_ntz(_extracted_at)                       as _extracted_at,
        _loaded_at,
        _source_file

    from typed

)

select * from renamed
