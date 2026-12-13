{{
    config(
        materialized='incremental',
        unique_key='session_id',
        incremental_strategy='merge',
        on_schema_change='sync_all_columns'
    )
}}
-- One row per web/app session. Incremental by event date: each run rebuilds every session that
-- has an event on or after the day before the latest session start already loaded.
with events as (

    select * from {{ ref('stg_urbancart__web_events') }}

),

{% if is_incremental() %}
touched as (

    select distinct session_id
    from events
    where event_at_ist::date >= (select coalesce(max(session_start_date), '1900-01-01'::date) - 1 from {{ this }})

),
{% endif %}

sessions as (

    select
        e.session_id,
        max(e.customer_id)                                                    as source_customer_id,
        max(e.anonymous_id)                                                   as anonymous_id,
        min(e.event_at_ist)                                                   as session_start_ist,
        max(e.event_at_ist)                                                   as session_end_ist,
        max(e.device)                                                         as device,
        min_by(e.utm_source, iff(e.utm_source is null, null, e.event_at_utc)) as utm_source,
        min_by(e.utm_medium, iff(e.utm_medium is null, null, e.event_at_utc)) as utm_medium,
        count(*)                                                              as events,
        count_if(e.event_name = 'page_view')                                  as page_views,
        count_if(e.event_name = 'product_view')                               as product_views,
        count_if(e.event_name = 'add_to_cart')                                as add_to_carts,
        count_if(e.event_name = 'begin_checkout') > 0                         as has_reached_checkout,
        count_if(e.event_name = 'purchase') > 0                               as has_purchased,
        max(iff(e.event_name = 'purchase', e.order_id, null))                 as order_id,
        count_if(e.has_invalid_properties)                                    as invalid_property_events,
        max(e._loaded_at)                                                     as _changed_at
    from events as e
    {% if is_incremental() %}
    inner join touched as t on t.session_id = e.session_id
    {% endif %}
    group by 1

)

select
    s.session_id,
    {{ key_or_unknown('c.customer_key') }}                          as customer_key,
    s.source_customer_id is null                                    as is_anonymous,
    s.anonymous_id,
    s.session_start_ist,
    s.session_start_ist::date                                       as session_start_date,
    coalesce(to_number(to_char(s.session_start_ist::date, 'YYYYMMDD')), -1) as date_key,
    s.session_end_ist,
    datediff(second, s.session_start_ist, s.session_end_ist)       as session_duration_sec,
    s.device,
    coalesce(s.utm_source, '(none)')                                as utm_source,
    s.utm_medium,
    s.events,
    s.page_views,
    s.product_views,
    s.add_to_carts,
    s.has_reached_checkout,
    s.has_purchased,
    s.order_id,
    s.invalid_property_events,
    s._changed_at
from sessions as s
left join {{ ref('int_customer_id_map') }} as m
    on m.source_customer_id = s.source_customer_id
left join {{ ref('dim_customer') }} as c
    on c.customer_id = m.customer_id
   and s.session_start_ist >= c.valid_from and s.session_start_ist < c.valid_to
