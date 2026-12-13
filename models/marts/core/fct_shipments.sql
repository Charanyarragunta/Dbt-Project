{{
    config(
        materialized='incremental',
        unique_key='shipment_id',
        incremental_strategy='merge',
        on_schema_change='sync_all_columns'
    )
}}
-- One row per shipment (online orders). On-time = delivered date (IST) <= promised date.
-- In-transit and RTO shipments have is_on_time NULL (excluded from the rate); shipments delivered
-- before they were shipped carry data_issue_flag and are also excluded.
with shipments as (

    select * from {{ ref('stg_urbancart__shipments') }}
    {{ changed_since_last_run('_loaded_at') }}

)

select
    shipment_id,
    order_id,
    coalesce(to_number(to_char(shipped_at_ist::date, 'YYYYMMDD')), -1) as date_key,
    carrier,
    tracking_number,
    ship_to_city,
    shipped_at_ist                                                  as shipped_ts_ist,
    delivered_at_ist                                                as delivered_ts_ist,
    promised_delivery_date                                          as promised_date,
    shipment_status,
    coalesce(delivered_at_ist < shipped_at_ist, false)              as data_issue_flag,
    iff(delivered_at_ist >= shipped_at_ist,
        datediff(day, shipped_at_ist::date, delivered_at_ist::date), null) as delivery_days,
    case
        when shipment_status <> 'DELIVERED' or delivered_at_ist is null then null
        when delivered_at_ist < shipped_at_ist then null
        else delivered_at_ist::date <= promised_delivery_date
    end                                                             as is_on_time,
    _loaded_at                                                      as _changed_at
from shipments
