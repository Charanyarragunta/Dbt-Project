with source as (

    select * from {{ source('urbancart', 'shipments') }}
    {{ dedupe('shipment_id', 'try_to_timestamp_ntz(_extracted_at) desc') }}

),

renamed as (

    select
        shipment_id,
        order_id,
        case upper(replace(trim(carrier), ' ', ''))
            when 'BLUEDART'   then 'BlueDart'
            when 'DELHIVERY'  then 'Delhivery'
            when 'EKART'      then 'Ekart'
            when 'XPRESSBEES' then 'XpressBees'
            when 'SHADOWFAX'  then 'Shadowfax'
            else trim(carrier)
        end                                                       as carrier,
        trim(tracking_number)                                     as tracking_number,
        -- no offset in source: IST local time
        try_to_timestamp_ntz(shipped_ts)                          as shipped_at_ist,
        try_to_timestamp_ntz(delivered_ts)                        as delivered_at_ist,
        try_to_date(promised_delivery_date, 'YYYY-MM-DD')         as promised_delivery_date,
        upper(trim(shipment_status))                              as shipment_status, -- DELIVERED | RTO | IN_TRANSIT
        initcap(trim(ship_to_city))                               as ship_to_city,
        try_to_timestamp_ntz(_extracted_at)                       as _extracted_at,
        _loaded_at,
        _source_file

    from source

)

select * from renamed
