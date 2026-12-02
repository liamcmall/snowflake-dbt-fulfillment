{# Fails on every row where the expression is not true. Written here instead of pulling in a package. #}
{% test expression_is_true(model, expression, column_name=None) %}
select *
from {{ model }}
where not ({{ expression }})
{% endtest %}
