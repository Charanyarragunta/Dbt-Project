{# Text amount -> NUMBER(18,2). Handles rupee sign, "Rs.", thousands separators and spaces
   (drops "Rs." then every character that is not a digit, dot or minus; no non-ASCII literal needed). #}
{% macro to_amount(column_name) -%}
    try_to_number(regexp_replace(replace({{ column_name }}, 'Rs.', ''), '[^0-9.-]', ''), 18, 2)
{%- endmacro %}

{# Y/N, Yes/No, TRUE/false, 1/0 -> BOOLEAN; anything else -> NULL. #}
{% macro to_boolean(column_name) -%}
    case
        when upper(trim({{ column_name }})) in ('Y', 'YES', 'TRUE', 'T', '1') then true
        when upper(trim({{ column_name }})) in ('N', 'NO', 'FALSE', 'F', '0') then false
    end
{%- endmacro %}

{# Keep one row per key: latest by the given order, ties broken by load order. #}
{% macro dedupe(partition_by, order_by='_loaded_at desc') -%}
    qualify row_number() over (
        partition by {{ partition_by }}
        order by {{ order_by }}, _loaded_at desc, _source_file desc, _source_row desc
    ) = 1
{%- endmacro %}
