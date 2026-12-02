-- Not part of the build. Compile with `dbt compile` and run by hand to see the error size.
--
-- The kind of query that looks right and is wrong: join order headers to their lines,
-- then sum a header column. Each order total is counted once per line (1 to 7 times).
-- On TPC-H that inflates revenue about 5x. fct_orders exists so this join is never needed.

with wrong as (
    select sum(o.o_totalprice) as total_sales
    from {{ source('tpch', 'orders') }} o
    join {{ source('tpch', 'lineitem') }} l on l.l_orderkey = o.o_orderkey
),
right_ as (
    select sum(order_total_price) as total_sales from {{ ref('fct_orders') }}
)
select
    wrong.total_sales                        as fanned_out_total,
    right_.total_sales                       as correct_total,
    wrong.total_sales / right_.total_sales   as inflation_factor
from wrong cross join right_
