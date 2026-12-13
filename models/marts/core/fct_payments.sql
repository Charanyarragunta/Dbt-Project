{{
    config(
        materialized='incremental',
        unique_key='payment_id',
        incremental_strategy='merge',
        on_schema_change='sync_all_columns'
    )
}}
-- One row per payment event (attempt, success or refund).
select
    payment_id,
    order_id,
    coalesce(to_number(to_char(paid_at_ist::date, 'YYYYMMDD')), -1) as date_key,
    paid_at_ist                                                     as payment_ts_ist,
    payment_method,
    is_method_inherited,
    payment_status,
    amount,
    is_refund,
    gateway,
    _loaded_at                                                      as _changed_at
from {{ ref('int_payments') }}
{{ changed_since_last_run('_loaded_at') }}
