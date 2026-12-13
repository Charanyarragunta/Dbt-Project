with source as (

    select * from {{ source('urbancart', 'stores') }}
    {{ dedupe('store_id') }}

),

states as (

    select * from {{ ref('state_region_mapping') }}

),

renamed as (

    select
        st.store_id,
        trim(st.store_name)                                       as store_name,
        trim(st.store_type)                                       as store_type,
        initcap(trim(st.city))                                    as city,
        s.state_code,
        coalesce(s.state_name, trim(st.state))                    as state_name,
        trim(st.region)                                           as region,
        trim(st.pincode)                                          as pincode,
        try_to_number(st.area_sqft)                               as area_sqft,
        trim(st.manager_name)                                     as manager_name,
        try_to_date(st.open_date, 'YYYY-MM-DD')                   as opened_on,
        try_to_date(st.close_date, 'DD-MM-YYYY')                  as closed_on,
        upper(trim(st.store_status))                              as store_status,
        upper(trim(st.store_status)) = 'OPEN'                     as is_open,
        try_to_timestamp_ntz(st._extracted_at)                    as _extracted_at,
        st._loaded_at,
        st._source_file

    from source as st
    left join states as s
        on upper(trim(st.state)) in (upper(s.state_code), upper(s.state_name))

)

select * from renamed
