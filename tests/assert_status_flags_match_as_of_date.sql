-- The source's own flags must agree with the as-of date logic. If they don't,
-- the as_of_date var is wrong for this dataset and every delivery metric is off.
select order_line_id, line_status, return_flag, ship_date, receipt_date
from {{ ref('fct_order_lines') }}
where (line_status = 'F') <> is_shipped
   or (return_flag in ('R', 'A')) <> is_received
