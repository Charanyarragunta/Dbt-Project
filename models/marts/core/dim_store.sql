-- One row per physical store, plus WEB and APP channel rows and the Unknown member '-1'.
select
    {{ dbt_utils.generate_surrogate_key(['store_id']) }}       as store_key,
    store_id,
    store_name,
    store_type,
    city,
    state_name                                                 as state,
    state_code,
    region,
    area_sqft,
    opened_on                                                  as open_date,
    closed_on                                                  as close_date,
    is_open,
    'STORE'                                                    as channel
from {{ ref('stg_urbancart__stores') }}

union all

select
    {{ dbt_utils.generate_surrogate_key(['channel']) }}, channel, channel_name, 'Online', null, null, null,
    'Online', null, null, null, true, channel
from (select 'WEB' as channel, 'UrbanCart Website' as channel_name
      union all
      select 'APP', 'UrbanCart App')

union all

select '{{ var("unknown_key") }}', '{{ var("unknown_key") }}', 'Unknown store', 'Unknown', null, null, null, 'Unknown',
       null, null, null, false, 'UNKNOWN'
