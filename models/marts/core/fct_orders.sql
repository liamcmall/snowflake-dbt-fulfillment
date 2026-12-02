{#
  One row per order. Line measures are aggregated here, once, so nobody has to
  join orders to lines and sum a header column (which multiplies it by the line count).
#}
with lines as (
    select
        order_key,
        count(*)                                                      as line_count,
        sum(line_total_cents)                                         as lines_total_cents,
        sum(net_revenue)                                              as net_revenue,
        sum(case when is_shipped then 1 else 0 end)                   as lines_shipped,
        sum(case when is_received then 1 else 0 end)                  as lines_received,
        sum(case when is_on_time then 1 else 0 end)                   as lines_on_time
    from {{ ref('fct_order_lines') }}
    group by order_key
),

orders as (
    select * from {{ ref('stg_tpch__orders') }}
)

select
    orders.order_key,
    orders.customer_key,
    orders.order_date,
    orders.order_status,
    orders.order_priority,
    orders.order_total_price,
    cast(round(orders.order_total_price * 100, 0) as bigint)          as order_total_cents,
    lines.lines_total_cents,
    lines.line_count,
    lines.net_revenue,
    lines.lines_shipped,
    lines.lines_received,
    lines.lines_on_time,
    case
        when lines.lines_shipped = lines.line_count then 'F'
        when lines.lines_shipped = 0 then 'O'
        else 'P'
    end                                                               as order_status_from_lines,
    lines.lines_received = lines.line_count                           as is_fully_received,
    case when lines.lines_received = lines.line_count
         then lines.lines_on_time = lines.line_count end              as is_on_time_complete
from orders
left join lines
    on orders.order_key = lines.order_key
