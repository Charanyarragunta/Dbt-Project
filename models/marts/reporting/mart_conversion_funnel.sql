-- Online conversion funnel by session date (IST) x device x utm_source.
-- A session counts at a step if it has at least one event of that step.
with daily as (

    select
        session_start_date,
        device,
        utm_source,
        count(*)                                    as sessions,
        count_if(product_views > 0)                 as sessions_with_product_view,
        count_if(add_to_carts > 0)                  as sessions_with_add_to_cart,
        count_if(has_reached_checkout)              as sessions_with_checkout,
        count_if(has_purchased)                     as sessions_with_purchase
    from {{ ref('fct_web_sessions') }}
    group by 1, 2, 3

)

select
    *,
    round(100 * sessions_with_product_view / nullif(sessions, 0), 2)                  as view_rate_pct,
    round(100 * sessions_with_add_to_cart / nullif(sessions_with_product_view, 0), 2) as view_to_cart_pct,
    round(100 * sessions_with_checkout / nullif(sessions_with_add_to_cart, 0), 2)     as cart_to_checkout_pct,
    round(100 * sessions_with_purchase / nullif(sessions_with_checkout, 0), 2)        as checkout_to_purchase_pct,
    round(100 * sessions_with_purchase / nullif(sessions, 0), 2)                      as overall_conversion_pct
from daily
