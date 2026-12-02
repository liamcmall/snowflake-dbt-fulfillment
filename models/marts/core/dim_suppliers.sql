select
    s.supplier_key,
    s.supplier_name,
    n.nation_name,
    n.region_name
from {{ ref('stg_tpch__suppliers') }} as s
left join {{ ref('stg_tpch__nations') }} as n
    on s.nation_key = n.nation_key
