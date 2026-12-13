-- Order lines that cannot be counted as sales, kept so nothing disappears silently.
-- Count them: select rejection_reason, count(*) from this model group by 1.
select
    l.order_line_id,
    l.order_id,
    l.product_id,
    l.quantity,
    l.unit_price,
    l.discount_amount,
    l.line_total,
    case
        when o.order_id is null then 'ORDER_NOT_FOUND'
        when not l.is_valid_line then 'QUANTITY_NOT_POSITIVE'
    end                                   as rejection_reason,
    l._source_file,
    l._loaded_at
from {{ ref('stg_urbancart__sales_order_lines') }} as l
left join {{ ref('stg_urbancart__sales_orders') }} as o
    on o.order_id = l.order_id
where o.order_id is null
   or not l.is_valid_line
