-- Row-count check per load: every file in RAW must hold exactly the rows of the source file
-- (header excluded), and every file in RAW must be in the inventory seed.
with loaded as (

    {% set tables = ['customers', 'products', 'stores', 'promotions', 'sales_orders', 'sales_order_lines',
                     'payments', 'shipments', 'returns', 'inventory_weekly_snapshot', 'web_events'] %}
    {% for t in tables %}
    select '{{ t | upper }}' as source_table, _source_file as source_file, count(*) as loaded_rows
    from {{ source('urbancart', t) }}
    group by 1, 2
    {% if not loop.last %}union all{% endif %}
    {% endfor %}

)

select
    l.source_table,
    l.source_file,
    l.loaded_rows,
    e.expected_rows
from loaded as l
left join {{ ref('raw_file_row_counts') }} as e
    on e.source_file = l.source_file
   and e.source_table = l.source_table
where e.expected_rows is null
   or e.expected_rows <> l.loaded_rows
