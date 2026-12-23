{#
    Reconciliation test: the total of a column must match the total of a column
    in another model, within a tolerance. Fails with one row showing both totals.
#}
{% test sum_matches(model, column_name, compare_model, compare_column, tolerance=0.01) %}
with a as (select coalesce(sum({{ column_name }}), 0) as total from {{ model }}),
     b as (select coalesce(sum({{ compare_column }}), 0) as total from {{ compare_model }})
select a.total as model_total, b.total as compare_total
from a cross join b
where abs(a.total - b.total) > {{ tolerance }}
{% endtest %}
