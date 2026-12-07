"""Explainable compliance risk scoring for exported SQL summary rows.

Ground-truth labels are deliberately not accepted as inputs.
"""
from __future__ import annotations

import argparse
import csv
from datetime import date
from pathlib import Path


def number(value, default=0.0):
    try:
        return float(value) if value not in (None, "") else default
    except (TypeError, ValueError):
        return default


def parse_date(value):
    return date.fromisoformat(str(value)[:10]) if value else None


def assess_row(row: dict) -> dict:
    expected = number(row.get("expected_total_contribution"))
    declared = number(row.get("declared_total_contribution"))
    paid = number(row.get("total_paid"))
    expected_wages = number(row.get("expected_contributory_wages"))
    declared_wages = number(row.get("declared_contributory_wages"))
    gross_payroll = number(row.get("gross_payroll_total"))
    prior_avg_gross_payroll = number(row.get("prior_avg_gross_payroll"))
    employee_count = int(number(row.get("expected_employee_count")))
    prior_count = int(number(row.get("prior_employee_count")))
    due = parse_date(row.get("due_date"))
    payment_date = parse_date(row.get("last_payment_date"))
    return_date = parse_date(row.get("return_submitted_date"))
    today = parse_date(row.get("as_of_date")) or date.today()
    submitted = str(row.get("return_submitted", "")).lower() in {"true", "1", "yes"}

    flags = {
        "MISSING_RETURN": not submitted and due is not None and today > due,
        "DECLARATION_SHORTFALL": submitted and expected > 0 and declared < expected * 0.95,
        "PAYMENT_SHORTFALL": due is not None and today > due and expected > 0 and paid < expected * 0.95,
        "LATE_PAYMENT": payment_date is not None and due is not None and payment_date > due,
        "LATE_RETURN": return_date is not None and due is not None and return_date > due,
        "REGISTRATION_REVIEW": str(row.get("registration_status", "ACTIVE")).upper() != "ACTIVE",
        "PAYROLL_MISMATCH": submitted and expected_wages > 0 and declared_wages < expected_wages * 0.95,
        "HEADCOUNT_DROP": prior_count > 0 and employee_count < prior_count * 0.70,
        "PAYROLL_SPIKE": prior_avg_gross_payroll > 0 and gross_payroll > prior_avg_gross_payroll * 1.75,
    }
    weights = {"MISSING_RETURN": 30, "DECLARATION_SHORTFALL": 30,
               "PAYMENT_SHORTFALL": 35, "LATE_PAYMENT": 25, "LATE_RETURN": 20,
               "REGISTRATION_REVIEW": 15, "PAYROLL_MISMATCH": 25,
               "HEADCOUNT_DROP": 15, "PAYROLL_SPIKE": 20}
    score = min(100, sum(weights[k] for k, enabled in flags.items() if enabled))
    result = dict(row)
    for name, enabled in flags.items():
        result[f"flag_{name.lower()}"] = bool(enabled)
    result["risk_score"] = score
    result["risk_tier"] = "HIGH" if score >= 60 else "MEDIUM" if score >= 30 else "LOW"
    result["risk_reasons"] = "; ".join(name for name, enabled in flags.items() if enabled)
    result["outstanding_amount"] = round(max(expected - paid, 0), 2)
    return result


def run(input_csv: Path, output_csv: Path) -> int:
    with input_csv.open("r", newline="", encoding="utf-8-sig") as source:
        rows = [assess_row(row) for row in csv.DictReader(source)]
    if not rows:
        raise ValueError(f"No records found in {input_csv}")
    output_csv.parent.mkdir(parents=True, exist_ok=True)
    with output_csv.open("w", newline="", encoding="utf-8-sig") as target:
        writer = csv.DictWriter(target, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)
    return len(rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, required=True, help="CSV exported from employer_monthly_compliance")
    parser.add_argument("--output", type=Path, default=Path("data/generated/risk_scored.csv"))
    args = parser.parse_args()
    print(f"Scored {run(args.input, args.output):,} employer-period rows.")
