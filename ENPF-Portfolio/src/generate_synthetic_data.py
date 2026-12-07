"""Generate reproducible, entirely fictional employer-compliance records."""
from __future__ import annotations

import argparse
import csv
import random
from calendar import monthrange
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

SEED = 1974
START = date(2025, 1, 1)
END = date(2026, 10, 1)
SECTORS = ["Retail", "Construction", "Manufacturing", "Agriculture", "Hospitality", "Transport", "Professional Services"]
REGIONS = ["Hhohho", "Manzini", "Shiselweni", "Lubombo"]
CEILINGS = {2025: 4000.0, 2026: 4300.0}


def periods_between(start: date, end: date):
    current = date(start.year, start.month, 1)
    while current <= end:
        yield current
        current = date(current.year + (current.month // 12), current.month % 12 + 1, 1)


def due_date(period: date) -> date:
    next_month = date(period.year + period.month // 12, period.month % 12 + 1, 1)
    return next_month - timedelta(days=1) + timedelta(days=21)


def write_csv(path: Path, rows: list[dict]):
    path.parent.mkdir(parents=True, exist_ok=True)
    if not rows:
        raise ValueError(f"No rows to write for {path.name}")
    with path.open("w", newline="", encoding="utf-8-sig") as target:
        writer = csv.DictWriter(target, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def generate(output_dir: Path, seed: int = SEED) -> dict[str, int]:
    rng = random.Random(seed)
    employers, payroll, returns, payments, truth = [], [], [], [], []
    months = list(periods_between(START, END))

    for index in range(1, 31):
        employer_id = f"EMP-{index:04d}"
        employers.append({
            "employer_id": employer_id,
            "employer_name": f"Demo Employer {index:04d}",
            "sector": SECTORS[(index - 1) % len(SECTORS)],
            "region": REGIONS[(index - 1) % len(REGIONS)],
            "registration_date": date(2017 + index % 8, 1 + index % 12, 1 + index % 26).isoformat(),
            "registration_status": "PENDING" if index % 13 == 0 else "ACTIVE",
        })
        worker_count = rng.randint(18, 42)
        worker_refs = [f"{employer_id}-W-{n:04d}" for n in range(1, worker_count + 1)]
        salaries = {ref: round(rng.uniform(1800, 9500), 2) for ref in worker_refs}

        for month_index, period in enumerate(months):
            active = list(worker_refs)
            if index == 18 and period >= date(2026, 7, 1):
                active = active[:max(1, int(worker_count * 0.55))]
                if period == date(2026, 7, 1):
                    truth.append({"employer_id": employer_id, "contribution_month": period.isoformat(),
                                  "scenario_code": "HEADCOUNT_DROP",
                                  "scenario_note": "Synthetic employee count dropped by approximately 45%."})

            ceiling = CEILINGS[period.year]
            expected_wages = 0.0
            for worker_index, employee_ref in enumerate(active):
                wage = salaries[employee_ref] * (1 + 0.015 * ((month_index % 5) - 2))
                if index == 20 and period == date(2026, 5, 1):
                    wage *= 2.4
                wage = round(max(800, wage), 2)
                expected_wages += min(wage, ceiling)
                payroll.append({
                    "payroll_id": f"PR-{index:04d}-{period:%Y%m}-{worker_index+1:04d}",
                    "employer_id": employer_id,
                    "employee_ref": employee_ref,
                    "contribution_month": period.isoformat(),
                    "gross_wages": f"{wage:.2f}",
                    "eligible_employee": "true",
                    "payroll_submitted_at": datetime(period.year, period.month, min(28, monthrange(period.year, period.month)[1]), 15, tzinfo=timezone.utc).isoformat(),
                })

            expected_total = round(expected_wages * 0.10, 2)
            declared_wages, declared_total = expected_wages, expected_total
            scenario_codes = []

            if index == 4 and period >= date(2025, 7, 1):
                declared_wages = round(expected_wages * 0.80, 2)
                declared_total = round(expected_total * 0.80, 2)
                scenario_codes.append(("UNDER_DECLARATION", "Declared wages and contributions are 20% below payroll-derived expectation."))

            if index == 10 and period >= date(2026, 2, 1):
                scenario_codes.append(("SHORT_PAYMENT", "Payment is deliberately set to 65% of expected contributions."))

            late_payment = index == 7 and month_index % 2 == 0
            if late_payment:
                scenario_codes.append(("LATE_PAYMENT", "Payment is received after the monitoring due date."))
            late_return = index == 22 and month_index % 3 == 0
            if late_return:
                scenario_codes.append(("LATE_RETURN", "Employer return is submitted after the monitoring due date."))

            missing_return = index == 13 and period in {date(2026, 3, 1), date(2026, 4, 1), date(2026, 5, 1)}
            if missing_return:
                scenario_codes.append(("MISSING_RETURN", "No employer return or payment record generated for this period."))

            if index == 20 and period == date(2026, 5, 1):
                scenario_codes.append(("PAYROLL_SPIKE", "Payroll values rose sharply; supporting records should be checked."))

            for code, note in scenario_codes:
                truth.append({"employer_id": employer_id, "contribution_month": period.isoformat(),
                              "scenario_code": code, "scenario_note": note})

            due = due_date(period)
            if not missing_return:
                returns.append({
                    "return_id": f"RET-{index:04d}-{period:%Y%m}",
                    "employer_id": employer_id,
                    "contribution_month": period.isoformat(),
                    "declared_employee_count": len(active),
                    "declared_contributory_wages": f"{declared_wages:.2f}",
                    "declared_total_contribution": f"{declared_total:.2f}",
                    "submitted_at": (due + timedelta(days=rng.randint(1, 10)) if late_return else due - timedelta(days=rng.randint(2, 15))).isoformat(),
                    "return_status": "SUBMITTED",
                })
                amount = expected_total
                if index == 10 and period >= date(2026, 2, 1):
                    amount = round(expected_total * 0.65, 2)
                if index == 4 and period >= date(2025, 7, 1):
                    amount = declared_total
                delay = rng.randint(-15, 0)
                if late_payment:
                    delay = rng.randint(8, 25)
                payments.append({
                    "payment_id": f"PAY-{index:04d}-{period:%Y%m}",
                    "employer_id": employer_id,
                    "contribution_month": period.isoformat(),
                    "amount_paid": f"{amount:.2f}",
                    "received_date": (due + timedelta(days=delay)).isoformat(),
                    "payment_reference": f"SYN-REF-{index:04d}-{period:%Y%m}",
                    "payment_status": "RECEIVED",
                })

    write_csv(output_dir / "employers.csv", employers)
    write_csv(output_dir / "payroll_records.csv", payroll)
    write_csv(output_dir / "employer_returns.csv", returns)
    write_csv(output_dir / "employer_payments.csv", payments)
    write_csv(output_dir / "ground_truth_scenarios.csv", truth)
    return {"employers": len(employers), "payroll_records": len(payroll),
            "employer_returns": len(returns), "employer_payments": len(payments),
            "ground_truth_scenarios": len(truth)}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Generate fictional employer compliance data.")
    parser.add_argument("--output", type=Path, default=Path("data/generated"))
    parser.add_argument("--seed", type=int, default=SEED)
    args = parser.parse_args()
    counts = generate(args.output, args.seed)
    print("Generated synthetic records:")
    for name, count in counts.items():
        print(f"  {name}: {count:,}")
    print(f"Output folder: {args.output.resolve()}")
