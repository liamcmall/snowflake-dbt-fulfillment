{#
  Every number the report shows should tie back to the source. This table holds the
  tie-outs, so they can be read in the warehouse, shown on a Power BI page, and
  enforced by a test (assert_reconciliation_ties_out).
  Source values are computed straight from the raw TPC-H tables, not from staging.
#}
with src_lines as (
    select
        count(*)                                                as line_count,
        sum(cast(l_extendedprice * (1 - l_discount) as decimal(18, 4))) as net_revenue
    from {{ source('tpch', 'lineitem') }}
),

src_orders as (
    select
        count(*)                                                as order_count,
        sum(cast(round(o_totalprice * 100, 0) as bigint))        as order_total_cents
    from {{ source('tpch', 'orders') }}
),

fct_l as (
    select
        count(*)                                                as line_count,
        sum(net_revenue)                                        as net_revenue,
        sum(line_total_cents)                                   as line_total_cents,
        sum(case when is_received then 1 else 0 end)            as lines_received,
        sum(case when is_on_time then 1 else 0 end)             as lines_on_time
    from {{ ref('fct_order_lines') }}
),

fct_o as (
    select count(*) as order_count, sum(order_total_cents) as order_total_cents
    from {{ ref('fct_orders') }}
),

mart as (
    select sum(lines_received) as lines_received, sum(lines_on_time) as lines_on_time
    from {{ ref('mart_delivery_monthly') }}
),

checks as (
    select 1 as check_order, 'Order lines: source vs fct_order_lines' as check_name,
           cast(src_lines.line_count as decimal(38, 4)) as expected_value,
           cast(fct_l.line_count as decimal(38, 4))     as actual_value
    from src_lines cross join fct_l
    union all
    select 2, 'Net revenue: source vs fct_order_lines',
           src_lines.net_revenue, fct_l.net_revenue
    from src_lines cross join fct_l
    union all
    select 3, 'Orders: source vs fct_orders',
           src_orders.order_count, fct_o.order_count
    from src_orders cross join fct_o
    union all
    select 4, 'Order header totals vs sum of line totals (cents)',
           src_orders.order_total_cents, fct_l.line_total_cents
    from src_orders cross join fct_l
    union all
    select 5, 'Received lines: fct_order_lines vs mart_delivery_monthly',
           fct_l.lines_received, mart.lines_received
    from fct_l cross join mart
    union all
    select 6, 'On-time lines: fct_order_lines vs mart_delivery_monthly',
           fct_l.lines_on_time, mart.lines_on_time
    from fct_l cross join mart
)

select
    check_order,
    check_name,
    expected_value,
    actual_value,
    actual_value - expected_value                              as difference,
    case when actual_value = expected_value then 'Ties out' else 'Does not tie' end as status
from checks
