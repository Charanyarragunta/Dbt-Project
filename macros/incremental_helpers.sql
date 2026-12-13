{# Incremental filter: source rows changed after the newest _changed_at already in the target. #}
{% macro changed_since_last_run(source_column='_changed_at') -%}
    {%- if is_incremental() -%}
    where {{ source_column }} > (select coalesce(max(_changed_at), '1900-01-01'::timestamp_ntz) from {{ this }})
    {%- endif -%}
{%- endmacro %}

{# Key of a dimension row, or the Unknown member when the lookup failed. #}
{% macro key_or_unknown(column_name) -%}
    coalesce({{ column_name }}, '{{ var("unknown_key") }}')
{%- endmacro %}
