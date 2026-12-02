{% docs metric_definitions %}
## Metric definitions

Each metric is defined once, here and in the SQL. Power BI measures only add up or divide
columns that dbt already produced; they do not re-derive business rules.

| Metric | Definition | Grain built at | Notes |
|---|---|---|---|
| Net revenue | sum(extended_price × (1 − discount_rate)) | order line | Excludes tax. Booked on order date. |
| Order total | order header `o_totalprice` | order | Includes tax. Ties to lines in whole cents (see `line_total_cents`). |
| Lines received | lines with receipt_date on or before the as-of date | order line | Planned receipts after the as-of date are excluded. |
| On-time line rate | lines on time ÷ lines received | order line | On time = received on or before commit date. |
| On-time complete order rate | orders with every line received on time ÷ fully received orders | order | Closest TPC-H gets to OTIF. "In full" cannot be measured: the data has no ordered vs. shipped quantity. |
| Return rate | lines returned ÷ lines received | order line | Only received lines can be returned. |
| Average days late | sum(days_late_vs_commit) ÷ lines received | order line | Negative means early. |

The as-of date is 1995-06-17, TPC-H's fixed "today" (dbt var `as_of_date`).
{% enddocs %}
