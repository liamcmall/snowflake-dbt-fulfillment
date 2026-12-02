select
    n.n_nationkey as nation_key,
    n.n_name      as nation_name,
    r.r_name      as region_name
from {{ source('tpch', 'nation') }} as n
inner join {{ source('tpch', 'region') }} as r
    on n.n_regionkey = r.r_regionkey
