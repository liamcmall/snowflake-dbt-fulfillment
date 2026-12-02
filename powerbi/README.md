# Power BI layer

The report sits on the dbt marts and adds no business logic of its own. If a number
needs a rule, the rule goes in dbt, gets a test, and Power BI reads the result.

## Connect

1. Power BI Desktop → Get data → Snowflake.
2. Server: your account URL host (`<account>.snowflakecomputing.com`). Warehouse: `TRANSFORM_WH`.
3. Sign in with the method your account allows. Under Advanced, set role `REPORTER`.
4. Pick these from `ANALYTICS` (schema `DBT_DEV_MARTS` and `DBT_DEV_REPORTING`, or `MARTS`/`REPORTING` after a prod run):
   `FCT_ORDER_LINES`, `FCT_ORDERS`, `DIM_CUSTOMERS`, `DIM_PARTS`, `DIM_SUPPLIERS`, `DIM_DATES`,
   `MART_DELIVERY_MONTHLY`, `RPT_RECONCILIATION`.
5. Storage mode: **Import**. SF1 is 6M order lines, which imports in a few minutes and keeps
   the report fast. DirectQuery would give fresher data at the cost of a query on every visual;
   it isn't needed here.

## Model

- Set `net_revenue`, `extended_price`, `discount_amount` to **Fixed decimal number**. They are
  4-decimal values in Snowflake; Fixed decimal keeps them exact so the tie-out page shows 0,
  not 0.0000001.
- Relationships (single direction, many-to-one):
  - `fct_order_lines[order_date]` → `dim_dates[date_day]` (active)
  - `fct_order_lines[receipt_date]` → `dim_dates[date_day]` (inactive; delivery measures turn it on with USERELATIONSHIP)
  - `fct_orders[order_date]` → `dim_dates[date_day]`
  - `fct_order_lines[customer_key]` → `dim_customers`, `[part_key]` → `dim_parts`, `[supplier_key]` → `dim_suppliers`
  - `fct_orders[customer_key]` → `dim_customers`
- Leave `fct_orders` and `fct_order_lines` unrelated to each other. Joining them is how
  header totals get counted once per line (see `analyses/fanout_trap.sql`).
- Mark `dim_dates` as the date table. Hide key columns.
- Paste measures from `measures.dax`.

## Pages

1. **Revenue.** Net revenue by order month; by region and market segment; average order value.
2. **Delivery.** On-time line rate by receipt month and ship mode; average days late;
   lines in transit as of the as-of date; return rate.
3. **Packaging formats.** Units shipped by container type (BAG, BOX, CASE, DRUM…) and size
   (SM to JUMBO), by region.
4. **Reconciliation.** Table of `rpt_reconciliation`, plus cards for the three
   `Tie-out Diff` measures. All should read 0. Screenshot this page for the write-up.

## Read the numbers honestly

TPC-H is generated data. Commit and receipt dates are random within ranges, so an on-time
rate near 38% and returns near 50% say nothing about a real supplier. The report shows that
the pipeline and the definitions are right, not that the business is doing well or badly.
