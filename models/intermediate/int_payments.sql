-- Payment events with a standard method for every row. Refund rows arrive without a method;
-- they inherit the method of the order's successful payment (flagged is_method_inherited).
with payments as (

    select * from {{ ref('stg_urbancart__payments') }}

),

order_method as (

    select order_id, payment_method
    from payments
    where payment_status = 'SUCCESS' and payment_method is not null
    qualify row_number() over (partition by order_id order by paid_at_utc desc, payment_id) = 1

)

select
    p.payment_id,
    p.order_id,
    p.paid_at_utc,
    p.paid_at_ist,
    coalesce(p.payment_method, om.payment_method)        as payment_method,
    p.payment_method is null and om.payment_method is not null as is_method_inherited,
    p.payment_method_raw,
    p.amount,
    p.payment_status,
    p.is_refund,
    p.gateway,
    p.gateway_ref,
    p._loaded_at
from payments as p
left join order_method as om
    on om.order_id = p.order_id
