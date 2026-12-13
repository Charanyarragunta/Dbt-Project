-- One row per day, 2023-01-01 to 2026-12-31. Fiscal year April-March; weeks start Monday.
with days as (

    {{ dbt_utils.date_spine(datepart="day", start_date="'2023-01-01'::date", end_date="'2027-01-01'::date") }}

),

festive as (

    -- sale windows of the Diwali, Republic Day and EOSS campaigns
    select start_date, end_date
    from {{ ref('stg_urbancart__promotions') }}
    where regexp_like(promo_code, '^(DIWALI|REPUBLIC|EOSS)[0-9]+$')

),

dates as (

    select
        date_day::date                                         as date_day,
        year(date_day)                                         as calendar_year,
        month(date_day)                                        as month_number,
        iff(month(date_day) >= 4, year(date_day), year(date_day) - 1) as fiscal_year_start
    from days

)

select
    to_number(to_char(d.date_day, 'YYYYMMDD'))                 as date_key,
    d.date_day                                                 as date_day,
    dayname(d.date_day)                                        as day_name_short,
    decode(dayofweekiso(d.date_day), 1, 'Monday', 2, 'Tuesday', 3, 'Wednesday', 4, 'Thursday',
           5, 'Friday', 6, 'Saturday', 7, 'Sunday')            as day_name,
    dayofweekiso(d.date_day)                                   as day_of_week_iso,
    weekiso(d.date_day)                                        as iso_week,
    yearofweekiso(d.date_day)                                  as iso_year,
    dateadd(day, 1 - dayofweekiso(d.date_day), d.date_day)     as week_start_date,
    d.month_number,
    monthname(d.date_day)                                      as month_name_short,
    to_char(d.date_day, 'YYYY-MM')                             as year_month,
    date_trunc('month', d.date_day)::date                      as month_start_date,
    quarter(d.date_day)                                        as calendar_quarter,
    d.calendar_year,
    'FY' || d.fiscal_year_start || '-' || right(to_char(d.fiscal_year_start + 1), 2) as fiscal_year,
    'FQ' || (floor(mod(d.month_number + 8, 12) / 3) + 1)::int  as fiscal_quarter,
    dayofweekiso(d.date_day) in (6, 7)                         as is_weekend,
    exists (
        select 1 from festive as f
        where d.date_day between f.start_date and f.end_date
    )                                                          as is_festive
from dates as d

union all

select
    -1 as date_key, null as date_day, null as day_name_short, 'Unknown' as day_name, null as day_of_week_iso,
    null as iso_week, null as iso_year, null as week_start_date, null as month_number, null as month_name_short,
    null as year_month, null as month_start_date, null as calendar_quarter, null as calendar_year,
    'Unknown' as fiscal_year, null as fiscal_quarter, false as is_weekend, false as is_festive
