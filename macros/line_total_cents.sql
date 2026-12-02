{#
  Order header totals in TPC-H are built from the lines in whole cents, truncating at each step:
      cents(extended_price) * (100 - discount%) / 100, truncated
      ... * (100 + tax%) / 100, truncated
  Summing the "obvious" decimal formula misses on most orders by a few cents.
  This reproduces the generator's arithmetic so header and lines tie out exactly.
  All inputs are non-negative, so floor() is the same as truncation.
#}
{% macro line_total_cents(extended_price, discount_rate, tax_rate) -%}
    cast(floor(
        floor(
            cast(round({{ extended_price }} * 100, 0) as bigint)
            * cast(round(100 - {{ discount_rate }} * 100, 0) as bigint)
            / 100
        )
        * cast(round(100 + {{ tax_rate }} * 100, 0) as bigint)
        / 100
    ) as bigint)
{%- endmacro %}
