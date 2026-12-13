-- One row per customer version (SCD2) from snp_customers, plus the Unknown member '-1'.
-- The first version of each customer is valid from 1900-01-01 so orders placed before the
-- CRM record's last update still find a version.
with versions as (

    select
        *,
        row_number() over (partition by customer_id order by dbt_valid_from) as version_number
    from {{ ref('snp_customers') }}

)

select
    {{ dbt_utils.generate_surrogate_key(['customer_id', 'dbt_valid_from']) }} as customer_key,
    customer_id,
    full_name,
    email,
    phone_number                                                as phone,
    gender,
    date_of_birth,
    case
        when date_of_birth is null then 'Unknown'
        when datediff(year, date_of_birth, current_date) - iff(dateadd(year, datediff(year, date_of_birth, current_date), date_of_birth) > current_date, 1, 0) < 18 then 'Under 18'
        when datediff(year, date_of_birth, current_date) - iff(dateadd(year, datediff(year, date_of_birth, current_date), date_of_birth) > current_date, 1, 0) < 25 then '18-24'
        when datediff(year, date_of_birth, current_date) - iff(dateadd(year, datediff(year, date_of_birth, current_date), date_of_birth) > current_date, 1, 0) < 35 then '25-34'
        when datediff(year, date_of_birth, current_date) - iff(dateadd(year, datediff(year, date_of_birth, current_date), date_of_birth) > current_date, 1, 0) < 45 then '35-44'
        when datediff(year, date_of_birth, current_date) - iff(dateadd(year, datediff(year, date_of_birth, current_date), date_of_birth) > current_date, 1, 0) < 55 then '45-54'
        when datediff(year, date_of_birth, current_date) - iff(dateadd(year, datediff(year, date_of_birth, current_date), date_of_birth) > current_date, 1, 0) < 65 then '55-64'
        else '65+'
    end                                                         as age_band,
    city,
    state_name                                                  as state,
    state_code,
    region,
    pincode,
    loyalty_tier,
    is_marketing_opt_in,
    account_status,
    signed_up_at::date                                          as signup_date,
    merged_customer_ids,
    is_merged,
    iff(version_number = 1, '1900-01-01'::timestamp_ntz, dbt_valid_from) as valid_from,
    coalesce(dbt_valid_to, '9999-12-31'::timestamp_ntz)         as valid_to,
    dbt_valid_to is null                                        as is_current,
    version_number
from versions

union all

select
    '{{ var("unknown_key") }}', '{{ var("unknown_key") }}', 'Unknown customer', null, null, 'U', null, 'Unknown',
    null, null, null, null, null, null, null, null, null, null, false,
    '1900-01-01'::timestamp_ntz, '9999-12-31'::timestamp_ntz, true, 1
