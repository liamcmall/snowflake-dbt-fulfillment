select
    p_partkey     as part_key,
    p_name        as part_name,
    p_mfgr        as manufacturer,
    p_brand       as brand,
    p_type        as part_type,
    p_size        as part_size,
    p_container   as container,
    cast(p_retailprice as decimal(18, 2)) as retail_price
from {{ source('tpch', 'part') }}
