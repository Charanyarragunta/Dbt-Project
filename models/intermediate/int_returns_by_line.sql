-- Approved returns rolled up to the order line. Returns value (business rule):
-- (line gross - line discount) x quantity_returned / quantity, APPROVED returns only.
select
    order_line_id,
    sum(iff(return_status = 'APPROVED', quantity_returned, 0)) as approved_quantity_returned,
    count_if(return_status = 'APPROVED')                       as approved_return_count,
    count(*)                                                   as return_count,
    max(_loaded_at)                                            as _loaded_at
from {{ ref('stg_urbancart__returns') }}
group by 1
