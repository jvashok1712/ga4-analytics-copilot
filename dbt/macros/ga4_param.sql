{#- Pull one value out of GA4's nested event_params array.
    Usage: {{ ga4_param('ga_session_id', 'int_value') }} -#}
{% macro ga4_param(key, value_type='string_value') -%}
  (select ep.value.{{ value_type }} from unnest(event_params) as ep where ep.key = '{{ key }}' limit 1)
{%- endmacro %}
