-- Football season of a date, named by its start year: the season runs from July to June,
-- so 2024-09-01 and 2025-02-01 both belong to season 2024 (2024/25).
-- Usage in a model: {{ football_season('some_table.some_date_column') }}
{% macro football_season(date_column) -%}
    (cast(extract(year from {{ date_column }}) as int)
        - case when extract(month from {{ date_column }}) < 7 then 1 else 0 end)
{%- endmacro %}
