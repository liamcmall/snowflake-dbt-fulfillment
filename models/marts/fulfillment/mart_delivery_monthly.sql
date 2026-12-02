{#
  Delivery performance by receipt month and ship mode. Received lines only.
  Columns are additive counts and sums. Rates are computed from them at query
  time (Power BI or SQL), never stored, so any slice still adds up.
#}
select
    cast(date_trunc('month', receipt_date) as date)            as receipt_month,
    ship_mode,
    count(*)                                                   as lines_received,
    sum(case when is_on_time then 1 else 0 end)                as lines_on_time,
    sum(case when is_returned then 1 else 0 end)               as lines_returned,
    sum(quantity)                                              as quantity_received,
    sum(net_revenue)                                           as net_revenue_received,
    sum(days_late_vs_commit)                                   as days_late_vs_commit_total,
    sum(order_to_receipt_days)                                 as order_to_receipt_days_total
from {{ ref('fct_order_lines') }}
where is_received
group by 1, 2
