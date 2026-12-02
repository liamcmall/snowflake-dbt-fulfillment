select
    c.customer_key,
    c.customer_name,
    c.market_segment,
    n.nation_name,
    n.region_name
from {{ ref('stg_tpch__customers') }} as c
left join {{ ref('stg_tpch__nations') }} as n
    on c.nation_key = n.nation_key
