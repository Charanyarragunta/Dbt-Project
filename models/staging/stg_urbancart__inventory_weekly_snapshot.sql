with source as (

    select * from {{ source('urbancart', 'inventory_weekly_snapshot') }}
    {{ dedupe('snapshot_date, store_id, product_id') }}

),

renamed as (

    select
        {{ dbt_utils.generate_surrogate_key(['snapshot_date', 'store_id', 'product_id']) }} as inventory_snapshot_id,
        try_to_date(snapshot_date, 'YYYY-MM-DD')                  as snapshot_date,
        store_id,
        product_id,
        try_to_number(on_hand_qty)                                as on_hand_qty,
        try_to_number(on_order_qty)                               as on_order_qty,
        try_to_number(reorder_point)                              as reorder_point,
        try_to_number(on_hand_qty) < 0                            as is_negative_stock,
        try_to_timestamp_ntz(_extracted_at)                       as _extracted_at,
        _loaded_at,
        _source_file

    from source

)

select * from renamed
