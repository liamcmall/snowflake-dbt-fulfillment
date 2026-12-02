# Data checks and what they caught

Results below are from the local DuckDB run at TPC-H scale 0.1 (600,572 order lines,
150,000 orders). Snowflake SF1 numbers will replace these once that run is done.

## Findings while building

| # | Finding | How it showed up | What changed |
|---|---|---|---|
| 1 | Order header totals did not match the sum of their lines on 143,474 of 150,000 orders (96%), by up to $0.12. | `assert_order_header_ties_to_lines`, using the textbook formula sum(price × (1 − discount) × (1 + tax)). | Did not widen the tolerance. The generator works in whole cents and truncates after the discount and again after tax. `line_total_cents` reproduces that, and all 150,000 orders tie to the cent. |
| 2 | Every line has a receipt date, including 304,481 lines that had not arrived by TPC-H's "today" (1995-06-17). Those dates are plans. | Profiling `receipt_date` against `return_flag` and `line_status`. | Delivery metrics count received lines only. `is_on_time` is null for anything not received, enforced by a test and a unit test. |
| 3 | 3,765 lines had shipped but not arrived. `line_status = 'F'` does not mean delivered. | Same profiling. | Added `is_in_transit`; "shipped" and "received" are separate flags. |
| 4 | Joining orders to lines and summing the header total inflates revenue 5.0×. | `analyses/fanout_trap.sql` ($106.85B vs. $21.36B). | `fct_orders` rolls line measures up once. The Power BI model keeps the two facts unrelated. |
| 5 | TPC-H has no ordered vs. shipped quantity, so OTIF's "in full" cannot be measured. | Reading the schema against the metric definition. | The order metric is named "on-time complete", not OTIF, and the limit is written into the definitions. |

## Tests that guard them

| Check | Type | Guards against |
|---|---|---|
| `rpt_reconciliation` + `assert_reconciliation_ties_out` | 6 tie-outs, source to mart | Lost or duplicated rows, revenue drift, mart not adding up to the fact table |
| `assert_order_header_ties_to_lines` | per order, in cents | Offsetting errors hidden inside a grand total |
| `assert_order_status_matches_lines` | header vs. lines | Header status disagreeing with its own lines |
| `assert_status_flags_match_as_of_date` | source flags vs. as-of logic | A wrong as-of date silently shifting every delivery metric |
| `equal_row_count` on the intermediate model | grain | Fan-out and dropped rows in joins |
| `expression_is_true`: `(is_on_time is null) = (not is_received)` | rule | Planned receipts counted as deliveries |
| `relationships` on every foreign key | integrity | Orphan lines, customers, parts, suppliers, dates |
| `accepted_values` on status codes and container parts | domain | New codes appearing unnoticed |
| 2 unit tests | logic on hand-built rows | Edge cases: received on the commit date, in transit, cent truncation |

Totals: 15 models, 70 data tests, 2 unit tests. All pass.

## Proving the tests can fail

`scripts/prove_tests.sh` plants four bugs one at a time and expects the build to fail.

| Planted bug | Caught by | Rows flagged |
|---|---|---|
| Line totals rounded the obvious way | `assert_order_header_ties_to_lines` | 143,474 orders |
| As-of date set to 1995-12-31 | `assert_status_flags_match_as_of_date` | 53,490 lines |
| Planned receipts counted as on time | `is_on_time` rule test (and the unit test) | 304,481 lines |
| Join to part-supplier on part only | `equal_row_count`, `unique` | 4× rows |

## Reconciliation at SF 0.1

| Check | Source | Model | Difference |
|---|---|---|---|
| Order lines | 600,572 | 600,572 | 0 |
| Net revenue | 20,535,072,231.4150 | 20,535,072,231.4150 | 0 |
| Orders | 150,000 | 150,000 | 0 |
| Header totals vs. line totals (cents) | 2,135,659,603,063 | 2,135,659,603,063 | 0 |
| Received lines, fact vs. monthly mart | 296,091 | 296,091 | 0 |
| On-time lines, fact vs. monthly mart | 112,381 | 112,381 | 0 |

Open item: confirm finding 1 on Snowflake's own SF1 copy. The local data comes from a
generator that matches the official one; Snowflake's copy should tie the same way.
