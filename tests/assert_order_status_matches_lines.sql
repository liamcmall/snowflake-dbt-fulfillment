-- The header's F/O/P status must agree with what its lines say about shipping.
select order_key, order_status, order_status_from_lines
from {{ ref('fct_orders') }}
where order_status <> order_status_from_lines
