with source as (

    select * from {{ source('urbancart', 'products') }}
    {{ dedupe('product_id', 'try_to_timestamp_ntz(updated_at) desc, try_to_timestamp_ntz(_extracted_at) desc') }}

),

renamed as (

    select
        product_id,
        upper(trim(sku))                                          as sku,
        trim(product_name)                                        as product_name,
        -- 'HOME & KITCHEN' / 'home & kitchen' / 'Home and Kitchen' -> 'Home & Kitchen'
        initcap(replace(lower(trim(category)), ' and ', ' & '))   as category,
        trim(sub_category)                                        as sub_category,
        trim(brand)                                               as brand,
        {{ to_amount('mrp') }}                                    as mrp,
        {{ to_amount('unit_cost') }}                              as unit_cost,
        try_parse_json(product_attributes)                        as product_attributes,
        product_attributes is not null
            and try_parse_json(product_attributes) is null        as has_invalid_attributes,
        try_parse_json(product_attributes):color::varchar         as color,
        try_parse_json(product_attributes):size::varchar          as size,
        try_parse_json(product_attributes):weight_g::number       as weight_g,
        try_parse_json(product_attributes):warranty_months::number as warranty_months,
        try_parse_json(product_attributes):shelf_life_days::number as shelf_life_days,
        try_parse_json(product_attributes):veg::boolean           as is_veg,
        try_to_date(launch_date, 'YYYY-MM-DD')                    as launch_date,
        {{ to_boolean('is_discontinued') }}                       as is_discontinued,
        try_to_timestamp_ntz(updated_at)                          as updated_at,
        try_to_timestamp_ntz(_extracted_at)                       as _extracted_at,
        _loaded_at,
        _source_file

    from source

)

select * from renamed
