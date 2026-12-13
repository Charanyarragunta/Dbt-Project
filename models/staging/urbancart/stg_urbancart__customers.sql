with source as (

    select * from {{ source('urbancart', 'customers') }}
    {{ dedupe('customer_id', 'try_to_timestamp_ntz(updated_at) desc, try_to_timestamp_ntz(_extracted_at) desc') }}

),

states as (

    select * from {{ ref('state_region_mapping') }}

),

renamed as (

    select
        c.customer_id,
        initcap(trim(c.first_name), ' ''-')                       as first_name,   -- proper case, keeps O'Brien / D'Souza
        initcap(trim(c.last_name), ' ''-')                        as last_name,
        nullif(lower(trim(c.email)), '')                          as email,
        -- +91 9876543210 / 98765-43210 / 9876543210 -> 9876543210
        nullif(right(regexp_replace(c.phone, '[^0-9]', ''), 10), '') as phone_number,
        case
            when upper(trim(c.gender)) in ('M', 'MALE')   then 'M'
            when upper(trim(c.gender)) in ('F', 'FEMALE') then 'F'
            when upper(trim(c.gender)) in ('O', 'OTHER')  then 'O'
            else 'U'
        end                                                       as gender,
        -- two formats in source: YYYY-MM-DD and DD/MM/YYYY; 1900-01-01 is a placeholder
        nullif(
            coalesce(try_to_date(c.date_of_birth, 'YYYY-MM-DD'), try_to_date(c.date_of_birth, 'DD/MM/YYYY')),
            '1900-01-01'::date
        )                                                         as date_of_birth,
        case initcap(trim(c.city))
            when 'Bangalore'  then 'Bengaluru'
            when 'Bombay'     then 'Mumbai'
            when 'Calcutta'   then 'Kolkata'
            when 'Gurgaon'    then 'Gurugram'
            when 'Mysore'     then 'Mysuru'
            when 'Trivandrum' then 'Thiruvananthapuram'
            when 'Vizag'      then 'Visakhapatnam'
            when 'Delhi'      then 'New Delhi'
            else initcap(trim(c.city))
        end                                                       as city,
        s.state_code,
        s.state_name,
        s.region,
        nullif(trim(c.pincode), '')                               as pincode,
        initcap(trim(c.loyalty_tier))                             as loyalty_tier,
        {{ to_boolean('c.marketing_opt_in') }}                    as is_marketing_opt_in,
        upper(trim(c.account_status))                             as account_status,
        try_to_timestamp_ntz(c.signup_ts)                         as signed_up_at,
        upper(trim(c.source_system))                              as source_system,
        try_to_timestamp_ntz(c.updated_at)                        as updated_at,
        try_to_timestamp_ntz(c._extracted_at)                     as _extracted_at,
        c._loaded_at,
        c._source_file

    from source as c
    -- state arrives as code (KA), name (Karnataka) or any casing / trailing spaces
    left join states as s
        on upper(trim(c.state)) in (upper(s.state_code), upper(s.state_name))

)

select * from renamed
