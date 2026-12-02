#!/usr/bin/env bash
# A test that cannot fail proves nothing. This plants four realistic bugs, one at a time,
# and checks that the build goes red for each. It restores the model after every run.
# Run from the project root after a clean `dbt build --target duckdb`.
set -uo pipefail
MODEL=models/intermediate/int_order_lines__fulfillment.sql
BACKUP=$(mktemp)
cp "$MODEL" "$BACKUP"
trap 'cp "$BACKUP" "$MODEL"' EXIT
failures=0

expect_red() {  # $1 = label, rest = extra dbt args
  local label=$1; shift
  if dbt build --target duckdb --exclude "test_type:unit" "$@" > /tmp/prove.log 2>&1; then
    echo "NOT CAUGHT: $label"; failures=$((failures + 1))
  else
    echo "caught:     $label -> $(grep -oE 'FAIL [0-9]+ [a-z_]+' /tmp/prove.log | head -2 | tr '\n' ' ')"
  fi
  cp "$BACKUP" "$MODEL"
}

python - "$MODEL" <<'PY'
import sys; p = sys.argv[1]; s = open(p).read()
s = s.replace("{{ line_total_cents('extended_price', 'discount_rate', 'tax_rate') }} as line_total_cents",
              "cast(round(extended_price * (1 - discount_rate) * (1 + tax_rate) * 100, 0) as bigint) as line_total_cents")
open(p, "w").write(s)
PY
expect_red "line totals rounded the obvious way instead of the generator's way"

expect_red "wrong as-of date" --vars '{as_of_date: "1995-12-31"}'

python - "$MODEL" <<'PY'
import sys; p = sys.argv[1]; s = open(p).read()
s = s.replace("""    case when receipt_date <= {{ as_of_date() }}
         then receipt_date <= commit_date end                     as is_on_time,""",
              """    receipt_date <= commit_date                                   as is_on_time,""")
open(p, "w").write(s)
PY
expect_red "planned receipts counted as on-time deliveries"

python - "$MODEL" <<'PY'
import sys; p = sys.argv[1]; s = open(p).read()
s = s.replace("""    left join orders
        on lines.order_key = orders.order_key
)""", """    left join orders
        on lines.order_key = orders.order_key
    left join {{ source('tpch', 'partsupp') }} ps
        on lines.part_key = ps.ps_partkey
)""")
open(p, "w").write(s)
PY
expect_red "join to part-supplier on part only (fans out 4x)"

exit $failures
