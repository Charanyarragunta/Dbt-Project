with source as (

    select * from {{ source('urbancart', 'payments') }}
    {{ dedupe('payment_id', 'try_to_timestamp_ntz(_extracted_at) desc') }}

),

renamed as (

    select
        payment_id,
        order_id,
        -- ISO-8601 with +05:30 offset
        convert_timezone('UTC', try_to_timestamp_tz(payment_ts))::timestamp_ntz as paid_at_utc,
        convert_timezone('Asia/Kolkata', try_to_timestamp_tz(payment_ts))::timestamp_ntz as paid_at_ist,
        trim(payment_method)                                      as payment_method_raw,
        -- standard codes: UPI, CARD, COD, NETBANKING, WALLET, CASH, BANK_TRANSFER (NULL = not supplied by source)
        case
            when payment_method is null or trim(payment_method) = '' then null
            when upper(replace(trim(payment_method), ' ', '_')) in ('UPI', 'UPI_INTENT')                              then 'UPI'
            when upper(replace(trim(payment_method), ' ', '_')) in ('CARD', 'CC', 'CREDIT_CARD', 'DEBIT_CARD', 'DC')  then 'CARD'
            when upper(replace(trim(payment_method), ' ', '_')) in ('COD', 'CASH_ON_DELIVERY')                        then 'COD'
            when upper(replace(trim(payment_method), ' ', '_')) in ('NB', 'NETBANKING', 'NET_BANKING')                then 'NETBANKING'
            when upper(replace(trim(payment_method), ' ', '_')) in ('WALLET', 'PAYTM_WALLET')                         then 'WALLET'
            when upper(replace(trim(payment_method), ' ', '_')) = 'CASH'                                              then 'CASH'
            when upper(replace(trim(payment_method), ' ', '_')) in ('BANK_TRANSFER', 'NEFT', 'IMPS', 'RTGS')          then 'BANK_TRANSFER'
            else 'UNMAPPED'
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
