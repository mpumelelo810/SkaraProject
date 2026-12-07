"""Insert generated synthetic CSVs into the isolated enpf_demo schema.

Requires a dedicated database connection string in a local .env file.
This loader inserts only; it never truncates or deletes existing rows.
"""
from __future__ import annotations

import csv
import os
from pathlib import Path

import psycopg
from dotenv import load_dotenv

DATA_DIR = Path("data/generated")
TABLES = [
    ("employers", "employer_id,employer_name,sector,region,registration_date,registration_status", "employers.csv"),
    ("payroll_records", "payroll_id,employer_id,employee_ref,contribution_month,gross_wages,eligible_employee,payroll_submitted_at", "payroll_records.csv"),
    ("employer_returns", "return_id,employer_id,contribution_month,declared_employee_count,declared_contributory_wages,declared_total_contribution,submitted_at,return_status", "employer_returns.csv"),
    ("employer_payments", "payment_id,employer_id,contribution_month,amount_paid,received_date,payment_reference,payment_status", "employer_payments.csv"),
    ("ground_truth_scenarios", "employer_id,contribution_month,scenario_code,scenario_note", "ground_truth_scenarios.csv"),
]


def load_file(conn, table: str, columns: str, path: Path) -> int:
    names = [part.strip() for part in columns.split(",")]
    placeholders = ",".join(["%s"] * len(names))
    sql = f"insert into enpf_demo.{table} ({columns}) values ({placeholders}) on conflict do nothing"
    inserted = 0
    with path.open("r", newline="", encoding="utf-8-sig") as source:
        reader = csv.DictReader(source)
        with conn.cursor() as cur:
            for row in reader:
                values = [row.get(name) for name in names]
                if "eligible_employee" in names:
                    idx = names.index("eligible_employee")
                    values[idx] = values[idx].lower() == "true"
                cur.execute(sql, values)
                inserted += cur.rowcount
    return inserted


def main():
    load_dotenv()
    dsn = os.getenv("SUPABASE_DB_URL")
    if not dsn:
        raise SystemExit("Set SUPABASE_DB_URL in a local .env file first.")
    if not DATA_DIR.exists():
        raise SystemExit("Generate data first with src/generate_synthetic_data.py")

    with psycopg.connect(dsn) as conn:
        for table, columns, filename in TABLES:
            path = DATA_DIR / filename
            if not path.is_file():
                raise SystemExit(f"Missing file: {path}")
            inserted = load_file(conn, table, columns, path)
            print(f"{table}: inserted {inserted:,} new rows (existing keys skipped).")


if __name__ == "__main__":
    main()
