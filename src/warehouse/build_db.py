#!/usr/bin/env python3
"""
build_db.py  -  Build the RexCorp warehouse skeleton from DDL.

Applies every .sql file in ddl/ (in lexical order) against a DuckDB database.
The DDL is idempotent (CREATE ... IF NOT EXISTS / CREATE OR REPLACE VIEW), so
this is safe to re-run. Use --reset for a clean rebuild from scratch.

Phase 1, Step 1 deliverable: this creates the empty staging/core/mart schema.
The structured generator (Step 2) and ETL (Step 3) populate it later.

Usage:
    python build_db.py                    # build/refresh ./data/rexcorp.duckdb
    python build_db.py --reset            # delete the db file, then rebuild
    python build_db.py --db /tmp/x.duckdb # custom database path
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

import duckdb

# Repo-relative defaults: <repo>/src/warehouse/build_db.py
WAREHOUSE_DIR = Path(__file__).resolve().parent
REPO_ROOT = WAREHOUSE_DIR.parents[1]
DEFAULT_DDL_DIR = WAREHOUSE_DIR / "ddl"
DEFAULT_DB_PATH = REPO_ROOT / "data" / "rexcorp.duckdb"


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    p = argparse.ArgumentParser(description="Build the RexCorp warehouse skeleton.")
    p.add_argument("--db", type=Path, default=DEFAULT_DB_PATH,
                   help=f"DuckDB file to build (default: {DEFAULT_DB_PATH})")
    p.add_argument("--ddl-dir", type=Path, default=DEFAULT_DDL_DIR,
                   help=f"Directory of ordered .sql files (default: {DEFAULT_DDL_DIR})")
    p.add_argument("--reset", action="store_true",
                   help="Delete the database file before building (clean rebuild).")
    return p.parse_args(argv)


def apply_ddl(con: duckdb.DuckDBPyConnection, ddl_dir: Path) -> list[Path]:
    sql_files = sorted(ddl_dir.glob("*.sql"))
    if not sql_files:
        raise FileNotFoundError(f"No .sql files found in {ddl_dir}")
    for sql_file in sql_files:
        sql = sql_file.read_text(encoding="utf-8")
        con.execute(sql)   # DuckDB executes all statements in the script
        print(f"  applied  {sql_file.name}")
    return sql_files


def summarise(con: duckdb.DuckDBPyConnection) -> None:
    rows = con.execute(
        """
        SELECT table_schema, table_type, COUNT(*) AS n
        FROM information_schema.tables
        WHERE table_schema IN ('staging', 'core', 'mart')
        GROUP BY table_schema, table_type
        ORDER BY table_schema, table_type
        """
    ).fetchall()
    print("\nObjects created:")
    for schema, ttype, n in rows:
        label = "views" if ttype == "VIEW" else "tables"
        print(f"  {schema:<8} {n} {label}")

    print("\nDetail:")
    detail = con.execute(
        """
        SELECT table_schema, table_name, table_type
        FROM information_schema.tables
        WHERE table_schema IN ('staging', 'core', 'mart')
        ORDER BY table_schema, table_type, table_name
        """
    ).fetchall()
    for schema, name, ttype in detail:
        tag = "view " if ttype == "VIEW" else "table"
        print(f"  [{tag}] {schema}.{name}")


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)

    if args.reset and args.db.exists():
        args.db.unlink()
        # DuckDB also writes a .wal sidecar; clear it on reset.
        wal = args.db.with_suffix(args.db.suffix + ".wal")
        if wal.exists():
            wal.unlink()
        print(f"reset: removed {args.db}")

    args.db.parent.mkdir(parents=True, exist_ok=True)

    print(f"building warehouse: {args.db}")
    con = duckdb.connect(str(args.db))
    try:
        apply_ddl(con, args.ddl_dir)
        summarise(con)
    finally:
        con.close()

    print("\nDone. Schema is ready for the Step 2 generator + Step 3 ETL.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
