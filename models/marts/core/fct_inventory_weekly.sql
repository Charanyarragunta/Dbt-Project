-- One row per store x product x week (Monday snapshots). Negative stock on hand is set to 0
-- and flagged (has_negative_on_hand).
select
    i.inventory_snapshot_id,
    i.snapshot_date,
    to_number(to_char(i.snapshot_date, 'YYYYMMDD'))                 as date_key,
    {{ key_or_unknown('s.store_key') }}                             as store_key,
    {{ key_or_unknown('p.product_key') }}                           as product_key,
    i.store_id,
    i.product_id,
    greatest(i.on_hand_qty, 0)                                      as on_hand_qty,
    i.on_hand_qty                                                   as on_hand_qty_raw,
    i.on_hand_qty < 0                                               as has_negative_on_hand,
    i.on_order_qty,
    i.reorder_point,
    greatest(i.on_hand_qty, 0) = 0                                  as is_stockout,
    greatest(i.on_hand_qty, 0) < i.reorder_point                    as is_below_reorder
from {{ ref('stg_urbancart__inventory_weekly_snapshot') }} as i
left join {{ ref('dim_store') }} as s
    on s.store_id = i.store_id
left join {{ ref('dim_product') }} as p
    on p.product_id = i.product_id
