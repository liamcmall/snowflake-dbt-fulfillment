{#
  One row per order line, with the order header attributes it needs and the
  delivery facts derived against the as-of date.

  The trap this model exists to avoid: TPC-H stores a receipt date on every line,
  including lines that have not shipped or arrived yet. Those dates are plans.
  Counting them as deliveries inflates on-time performance with orders that have
  not happened. Only lines received on or before the as-of date count.
#}
with lines as (
    select * from {{ ref('stg_tpch__lineitem') }}
),

orders as (
    select order_key, customer_key, order_date, order_priority
    from {{ ref('stg_tpch__orders') }}
),

joined as (
    select
        lines.*,
        orders.customer_key,
        orders.order_date,
        orders.order_priority
    from lines
    -- left join, then a not_null test on order_date: a missing header shows up as a failure, not a dropped row
    left join orders
        on lines.order_key = orders.order_key
)

select
    order_key * 10 + line_number                                  as order_line_id,  -- line_number is 1-7
    order_key,
    line_number,
    customer_key,
    part_key,
    supplier_key,
    order_date,
    ship_date,
    commit_date,
    receipt_date,
    ship_mode,
    order_priority,
    return_flag,
    line_status,
    quantity,
    extended_price,
    discount_rate,
    tax_rate,
    cast(extended_price * discount_rate as decimal(18, 4))       as discount_amount,
    cast(extended_price * (1 - discount_rate) as decimal(18, 4)) as net_revenue,
    {{ line_total_cents('extended_price', 'discount_rate', 'tax_rate') }} as line_total_cents,

    ship_date <= {{ as_of_date() }}                               as is_shipped,
    receipt_date <= {{ as_of_date() }}                            as is_received,
    ship_date <= {{ as_of_date() }}
        and receipt_date > {{ as_of_date() }}                     as is_in_transit,
    case when receipt_date <= {{ as_of_date() }}
         then receipt_date <= commit_date end                     as is_on_time,
    case when receipt_date <= {{ as_of_date() }}
         then {{ dbt.datediff('commit_date', 'receipt_date', 'day') }} end as days_late_vs_commit,
    case when receipt_date <= {{ as_of_date() }}
         then {{ dbt.datediff('order_date', 'receipt_date', 'day') }} end  as order_to_receipt_days,
    return_flag = 'R'                                             as is_returned
from joined
