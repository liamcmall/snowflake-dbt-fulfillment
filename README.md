# Fulfillment metrics on Snowflake and dbt

**Status: in progress.** Built and tested end to end on DuckDB. The Snowflake run and the
Power BI report are next.

A small analytics build on TPC-H, the order and shipment data that ships with every
Snowflake account. dbt turns the raw tables into tested staging models, a star schema and
one set of fulfillment metrics. Power BI reads the result and adds no logic of its own.

The point is the checks. Every mart ties back to the source, the tie-outs are a table you
can query, and `scripts/prove_tests.sh` shows the tests fail when they should. What the
checks found while building is in [docs/CHECKS.md](docs/CHECKS.md).

```
SNOWFLAKE_SAMPLE_DATA.TPCH_SF1          ANALYTICS (built by dbt)
  orders, lineitem,           staging       intermediate                     marts                          reporting
  customer, part,      --->   stg_tpch__*   int_order_lines__fulfillment --> fct_order_lines, fct_orders --> rpt_reconciliation
  supplier, nation,           (views)       (as-of logic, one row/line)      dim_customers, dim_parts,         |
  region                                                                     dim_suppliers, dim_dates,         v
                                                                             mart_delivery_monthly  ------> Power BI
```

## What the checks caught

- Order header totals missed the sum of their lines on 96% of orders, by up to $0.12. The
  generator truncates to whole cents after the discount and again after tax.
  `line_total_cents` reproduces that, and all 150,000 orders now tie to the cent. Widening
  the tolerance would have hidden it.
- Every line has a receipt date, including 304,481 that hadn't arrived by the data's
  "today". Those are planned dates, so delivery metrics count received lines only.
- Joining orders to lines and summing the header total inflates revenue 5.0 times
  ([analyses/fanout_trap.sql](analyses/fanout_trap.sql)). The two facts stay separate.
- TPC-H has no ordered quantity, so "in full" can't be measured. The order metric is called
  on-time complete, not OTIF.

15 models, 70 data tests and 2 unit tests, all passing. Four planted bugs, four failures.

## Data

TPC-H models a wholesale parts supplier: 1.5M orders and 6M order lines at scale 1, with
order, commit, ship and receipt dates, discounts, tax and returns. Its "today" is fixed at
1995-06-17. It is synthetic, so the rates it produces describe the generator, not a business.

## Metrics

Defined once in [models/marts/_metric_definitions.md](models/marts/_metric_definitions.md):
net revenue, order total, lines received, on-time line rate, on-time complete order rate,
return rate, average days late. The Power BI measures in [powerbi/measures.dax](powerbi/measures.dax)
only sum and divide dbt columns.

## Run it locally

No Snowflake account needed. CI runs the same steps on every push.

```bash
python -m venv .venv && source .venv/bin/activate     # Windows: .venv\Scripts\activate
pip install dbt-core==1.12.7 dbt-duckdb==1.11.1 tpchgen-cli==4.0.0
python scripts/load_local_tpch.py --scale 0.1
cp profiles.example.yml profiles.yml
export DBT_PROFILES_DIR=.                              # Windows: set DBT_PROFILES_DIR=.
dbt build --target duckdb                              # 15 models, 70 data tests, 2 unit tests
bash scripts/prove_tests.sh                            # four planted bugs, four failures
dbt docs generate --target duckdb && dbt docs serve    # lineage graph and column docs
```

## Run it on Snowflake

1. Make a key pair for the dbt service user:
   ```bash
   openssl genrsa 2048 | openssl pkcs8 -topk8 -inform PEM -out ~/.ssh/snowflake_dbt.p8 -nocrypt
   openssl rsa -in ~/.ssh/snowflake_dbt.p8 -pubout -out ~/.ssh/snowflake_dbt.pub
   ```
2. Paste the public key body into [setup/snowflake_setup.sql](setup/snowflake_setup.sql) and
   run it in Snowsight as ACCOUNTADMIN. It creates an XS warehouse with a 25-credit cap, the
   ANALYTICS database, a TRANSFORMER role for dbt, a read-only REPORTER role for Power BI,
   and the DBT_SVC user.
3. Build:
   ```bash
   pip install dbt-snowflake==1.12.5
   export SNOWFLAKE_ACCOUNT=<orgname-accountname>
   export SNOWFLAKE_PRIVATE_KEY_PATH=~/.ssh/snowflake_dbt.p8
   dbt build                      # dev schemas: DBT_DEV_STAGING, DBT_DEV_MARTS, ...
   dbt build --target prod        # STAGING, MARTS, REPORTING for Power BI
   ```
4. `select * from analytics.reporting.rpt_reconciliation order by 1;` should show 0 in every
   difference column.

The Power BI layer is described in [powerbi/README.md](powerbi/README.md).

## Next

- Run on Snowflake at SF1 and record the numbers in docs/CHECKS.md.
- Build the Power BI report, ending with a reconciliation page that reads 0.
- Make `fct_order_lines` incremental and show the tie-outs still hold.

## Limits

TPC-H is generated, so the business numbers are not meaningful. Nothing on Snowflake has
been run yet; all results so far are from DuckDB at scale 0.1.
