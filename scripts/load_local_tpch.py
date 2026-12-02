"""Build the local DuckDB copy of TPC-H that the `duckdb` dbt target reads.

Usage:
    pip install dbt-duckdb tpchgen-cli
    python scripts/load_local_tpch.py --scale 0.1

Generates TPC-H parquet files with tpchgen-cli, then loads them into data/tpch.duckdb
under schema tpch_sf. Scale 0.1 is about 600K order lines and runs in seconds.
"""
import argparse
import pathlib
import subprocess

import duckdb

TABLES = ["lineitem", "orders", "customer", "part", "supplier", "partsupp", "nation", "region"]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--scale", default="0.1")
    parser.add_argument("--db", default="data/tpch.duckdb")
    args = parser.parse_args()

    out = pathlib.Path("data/tpch_parquet")
    out.mkdir(parents=True, exist_ok=True)
    subprocess.run(["tpchgen-cli", "parquet", "-s", str(args.scale), "--output-dir", str(out)], check=True)

    con = duckdb.connect(args.db)
    con.execute("create schema if not exists tpch_sf")
    for table in TABLES:
        path = (out / f"{table}.parquet").as_posix()
        con.execute(f"create or replace table tpch_sf.{table} as select * from read_parquet('{path}')")
        rows = con.execute(f"select count(*) from tpch_sf.{table}").fetchone()[0]
        print(f"{table:<10} {rows:>10,}")
    con.close()


if __name__ == "__main__":
    main()
