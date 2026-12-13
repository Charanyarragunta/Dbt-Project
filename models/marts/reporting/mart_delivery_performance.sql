-- Delivery performance by ship month x carrier x ship-to city. on_time_pct is over delivered
-- shipments with trustworthy timestamps (in-transit, RTO and data-issue rows excluded).
select
    date_trunc('month', shipped_ts_ist)::date                       as ship_month_date,
    carrier,
    coalesce(ship_to_city, 'Unknown')                               as ship_to_city,
    count(*)                                                        as shipments,
    count_if(shipment_status = 'DELIVERED')                         as delivered,
    count_if(is_on_time)                                            as on_time,
    round(100 * count_if(is_on_time) / nullif(count(is_on_time), 0), 2) as on_time_pct,
    round(avg(delivery_days), 2)                                    as avg_delivery_days,
    percentile_cont(0.9) within group (order by delivery_days)      as p90_delivery_days,
    count_if(shipment_status = 'RTO')                               as rto_count,
    count_if(shipment_status = 'IN_TRANSIT')                        as in_transit_count,
    count_if(data_issue_flag)                                       as data_issue_count
from {{ ref('fct_shipments') }}
group by 1, 2, 3
