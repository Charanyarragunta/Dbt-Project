with source as (

    select * from {{ source('urbancart', 'payments') }}
    {{ dedupe('payment_id') }}

),

renamed as (

    select
        payment_id,
        order_id,
        -- ISO-8601 with +05:30 offset
        convert_timezone('UTC', try_to_timestamp_tz(payment_ts))::timestamp_ntz as paid_at_utc,
        convert_timezone('Asia/Kolkata', try_to_timestamp_tz(payment_ts))::timestamp_ntz as paid_at_ist,
        trim(payment_method)                                      as payment_method_raw,
        case upper(replace(trim(payment_method), ' ', '_'))
            when 'UPI'              then 'UPI'
            when 'UPI_INTENT'       then 'UPI'
            when 'CC'               then 'CREDIT_CARD'
            when 'CREDIT_CARD'      then 'CREDIT_CARD'
            when 'DEBIT_CARD'       then 'DEBIT_CARD'
            when 'CARD'             then 'CARD'          -- card type not specified in source
            when 'COD'              then 'COD'
            when 'CASH_ON_DELIVERY' then 'COD'
            when 'CASH'             then 'CASH'
            when 'NB'               then 'NETBANKING'
            when 'NETBANKING'       then 'NETBANKING'
            when 'NET_BANKING'      then 'NETBANKING'
            when 'WALLET'           then 'WALLET'
            when 'PAYTM_WALLET'     then 'WALLET'
            else 'UNKNOWN'
        end                                                       as payment_method,
        try_to_number(amount, 18, 2)                              as amount,         -- refunds are negative
        upper(trim(payment_status))                               as payment_status, -- SUCCESS | FAILED | REFUNDED
        upper(trim(payment_status)) = 'REFUNDED'                  as is_refund,
        nullif(trim(gateway_ref), '')                             as gateway_ref,
        nullif(trim(gateway), '')                                 as gateway,
        try_to_timestamp_ntz(_extracted_at)                       as _extracted_at,
        _loaded_at,
        _source_file

    from source

)

select * from renamed
