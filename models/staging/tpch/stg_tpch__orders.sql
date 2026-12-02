select
    o_orderkey                    as order_key,
    o_custkey                     as customer_key,
    o_orderstatus                 as order_status,      -- F = all lines shipped, O = none shipped, P = partly
    cast(o_totalprice as decimal(18, 2)) as order_total_price,  -- includes tax, after discount
    cast(o_orderdate as date)     as order_date,
    o_orderpriority               as order_priority,
    o_shippriority                as ship_priority
from {{ source('tpch', 'orders') }}
