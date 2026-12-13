-- One row per product (latest version), plus the Unknown member '-1' for order lines whose
-- product_id is not in the product master.
select
    {{ dbt_utils.generate_surrogate_key(['product_id']) }}     as product_key,
    product_id,
    sku,
    product_name,
    category,
    sub_category,
    brand,
    mrp,
    unit_cost,
    color,
    size,
    warranty_months,
    is_discontinued,
    launch_date,
    has_invalid_attributes
from {{ ref('stg_urbancart__products') }}

union all

select '{{ var("unknown_key") }}', '{{ var("unknown_key") }}', null, 'Unknown product', 'Unknown', 'Unknown', 'Unknown',
       null, null, null, null, null, null, null, false
