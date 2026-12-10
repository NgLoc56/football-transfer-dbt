-- By default dbt names the schema "<target schema>_<custom schema>", for example dbt_dev_dbt_staging.
-- This macro overrides that rule: if a model sets +schema, use exactly that name.
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
