-- One row per person (surviving customer_id). Descriptive attributes come from the most recently
-- updated CRM record of that person; signup is the earliest. Feeds the snp_customers SCD2 snapshot.
with customers as (

    select c.*, m.customer_id as surviving_customer_id
    from {{ ref('stg_urbancart__customers') }} as c
    inner join {{ ref('int_customer_id_map') }} as m
        on m.source_customer_id = c.customer_id

),

latest as (

    select *
    from customers
    qualify row_number() over (
        partition by surviving_customer_id
        order by updated_at desc nulls last, _loaded_at desc, customer_id
    ) = 1

),

members as (

    select
        surviving_customer_id,
        listagg(customer_id, ',') within group (order by signed_up_at, customer_id) as merged_customer_ids,
        count(*)                                                                    as source_record_count,
        min(signed_up_at)                                                           as signed_up_at,
        max(updated_at)                                                             as updated_at,
        max(_loaded_at)                                                             as _loaded_at
    from customers
    group by 1

)

select
    m.surviving_customer_id          as customer_id,
    l.first_name,
    l.last_name,
    trim(l.first_name || ' ' || coalesce(l.last_name, '')) as full_name,
    l.email,
    l.phone_number,
    l.gender,
    l.date_of_birth,
    l.city,
    l.state_code,
    l.state_name,
    l.region,
    l.pincode,
    l.loyalty_tier,
    l.is_marketing_opt_in,
    l.account_status,
    l.source_system,
    m.signed_up_at,
    m.merged_customer_ids,
    m.source_record_count,
    m.source_record_count > 1        as is_merged,
    m.updated_at,
    m._loaded_at
from members as m
inner join latest as l
    on l.surviving_customer_id = m.surviving_customer_id
