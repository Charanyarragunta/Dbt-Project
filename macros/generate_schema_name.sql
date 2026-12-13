{#
  dev  (any target except 'prod'): <your dev schema>_<layer>  e.g. DBT_SAI_STAGING
  prod (target name 'prod'):       <layer>                     e.g. STAGING, MARTS
  Set the target name to 'prod' in the dbt Cloud production environment.
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- elif target.name == 'prod' -%}
        {{ custom_schema_name | trim | upper }}
    {%- else -%}
        {{ target.schema }}_{{ custom_schema_name | trim | upper }}
    {%- endif -%}
{%- endmacro %}
