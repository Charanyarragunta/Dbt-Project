with source as (

    select * from {{ source('urbancart', 'returns') }}
    {{ dedupe('return_id', 'try_to_timestamp_ntz(_extracted_at) desc') }}

),

renamed as (

    select
        return_id,
        order_id,
        order_line_id,
        product_id,
        try_to_timestamp_ntz(return_requested_ts)                 as return_requested_at_ist,
        nullif(trim(return_reason), '')                           as return_reason_raw,
        case
            when nullif(trim(return_reason), '') is null                                  then 'UNKNOWN'
            when regexp_like(lower(trim(return_reason)), 'size.*')                        then 'SIZE_ISSUE'
            when regexp_like(lower(trim(return_reason)), 'damaged.*')                     then 'DAMAGED'
            when regexp_like(lower(trim(return_reason)), 'wrong.*')                       then 'WRONG_ITEM'
            when regexp_like(lower(trim(return_reason)), 'not[ _]as[ _]described.*')      then 'NOT_AS_DESCRIBED'
            when regexp_like(lower(trim(return_reason)), '.*quality.*')                   then 'QUALITY'
            when regexp_like(lower(trim(return_reason)), 'changed.*mind.*')               then 'CHANGED_MIND'
            when regexp_like(lower(trim(return_reason)), 'late.*')                        then 'LATE_DELIVERY'
            else 'OTHER'
        end                                                       as return_reason,
        try_to_number(quantity_returned)                          as quantity_returned,
        try_to_number(refund_amount, 18, 2)                       as refund_amount,
        upper(trim(return_status))                                as return_status,   -- APPROVED | REJECTED | PENDING
        upper(trim(return_channel))                               as return_channel,  -- PICKUP | STORE | STORE_DROP
        try_to_timestamp_ntz(_extracted_at)                       as _extracted_at,
        _loaded_at,
        _source_file

    from source

)

select * from renamed
