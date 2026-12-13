with source as (

    select * from {{ source('urbancart', 'web_events') }}
    {{ dedupe('event_id') }}

),

parsed as (

    select
        *,
        to_timestamp_ntz(try_to_number(event_ts_ms), 3) as event_at_utc_calc,   -- epoch ms, UTC
        try_parse_json(event_properties)                as props

    from source

),

renamed as (

    select
        event_id,
        session_id,
        anonymous_id,
        customer_id,
        lower(trim(event_name))                                   as event_name,
        event_at_utc_calc                                         as event_at_utc,
        convert_timezone('UTC', 'Asia/Kolkata', event_at_utc_calc) as event_at_ist,
        lower(trim(device))                                       as device,
        nullif(trim(app_version), '')                             as app_version,
        props                                                     as event_properties,
        event_properties is not null and props is null            as has_invalid_properties,
        props:page::varchar                                       as page_path,
        props:utm_source::varchar                                 as utm_source,
        props:utm_medium::varchar                                 as utm_medium,
        props:product_id::varchar                                 as product_id,
        props:price::number(18, 2)                                as price,
        props:quantity::number                                    as quantity,
        props:list_position::number                               as list_position,
        props:cart_items::number                                  as cart_items,
        props:step::varchar                                       as checkout_step,
        props:order_id::varchar                                   as order_id,
        props:revenue::number(18, 2)                              as revenue,
        props:currency::varchar                                   as currency,
        try_to_timestamp_ntz(_ingested_at)                        as _ingested_at,
        _loaded_at,
        _source_file

    from parsed

)

select * from renamed
