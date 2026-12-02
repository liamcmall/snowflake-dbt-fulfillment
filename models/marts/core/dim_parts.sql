{#
  Container codes are "<size> <type>", e.g. "SM CASE", "JUMBO DRUM", "WRAP PACK".
  Split so packaging can be grouped by format or by size.
  TPC-H has no packaging weights or materials, and none are invented here.
#}
select
    part_key,
    part_name,
    manufacturer,
    brand,
    part_type,
    part_size,
    container,
    split_part(container, ' ', 1) as container_size,
    split_part(container, ' ', 2) as container_type,
    retail_price
from {{ ref('stg_tpch__parts') }}
