-- Per order, not just in total: offsetting errors can hide in a grand total.
select order_key, order_total_cents, lines_total_cents
from {{ ref('fct_orders') }}
where order_total_cents <> lines_total_cents
   or lines_total_cents is null
