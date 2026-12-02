select
    l_orderkey                              as order_key,
    l_linenumber                            as line_number,
    l_partkey                               as part_key,
    l_suppkey                               as supplier_key,
    cast(l_quantity as decimal(18, 2))      as quantity,
    cast(l_extendedprice as decimal(18, 2)) as extended_price,   -- quantity x part retail price, before discount and tax
    cast(l_discount as decimal(4, 2))       as discount_rate,
    cast(l_tax as decimal(4, 2))            as tax_rate,
    l_returnflag                            as return_flag,      -- R returned, A accepted, N not yet received
    l_linestatus                            as line_status,      -- F shipped by the as-of date, O not yet shipped
    cast(l_shipdate as date)                as ship_date,
    cast(l_commitdate as date)              as commit_date,
    cast(l_receiptdate as date)             as receipt_date,
    l_shipinstruct                          as ship_instruction,
    l_shipmode                              as ship_mode
from {{ source('tpch', 'lineitem') }}
