-- Every CRM customer_id -> the surviving customer_id of the person it belongs to.
-- One person = one customer: records sharing an email (case-insensitive, trimmed) are merged;
-- the record with the earliest signup wins. Records without an email stand alone.
with customers as (

    select
        customer_id,
        signed_up_at,
        coalesce(email, 'no-email:' || customer_id) as person_key
    from {{ ref('stg_urbancart__customers') }}

)

select
    customer_id as source_customer_id,
    first_value(customer_id) over (
        partition by person_key
        order by signed_up_at asc nulls last, customer_id asc
    )           as customer_id,
    person_key
from customers
