-- One row per promo code, plus the Unknown member '-1' (orders using a code missing from the
-- promotions master, e.g. TEST100, map here).
select
    {{ dbt_utils.generate_surrogate_key(['promo_code']) }}     as promo_key,
    promo_code,
    promo_name,
    discount_type,
    discount_value,
    min_order_value,
    max_discount_cap,
    eligible_channel                                           as channel,
    start_date,
    end_date,
    is_active
from {{ ref('stg_urbancart__promotions') }}

union all

select '{{ var("unknown_key") }}', '{{ var("unknown_key") }}', 'Unknown promotion', null, null, null, null, null,
       null, null, false
