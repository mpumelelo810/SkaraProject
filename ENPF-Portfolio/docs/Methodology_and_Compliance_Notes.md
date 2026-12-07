# Methodology and compliance notes

## Scope

This is an educational demonstration of employer contribution monitoring. It is independent of ENPF and all records are synthetic.

## Reference rules

### Contribution wage ceilings
The ENPF public notice reproduces Legal Notice No. 5 of 2025 and lists monthly wage ceilings of E4,000 for 2025, E4,300 for 2026, E4,600 for 2027, E4,900 for 2028 and E5,200 for 2029.

The same notice states the 2026 maximum total contribution as E430 per employee, split E215:E215. The project represents this as a 10% total contribution rate and equal 5% employer / 5% employee shares. The total contribution amounts and splits modelled for other years are extrapolations from that assumption, not separately verified maximum amounts. Verify the operative rate and share rules independently before real use.

Official notice: https://enpf.co.sz/

### Due date
Section 14(3) of the SNPF Order, 1974 states that contributions are due within 21 days after the end of the month in which the last day of the relevant contribution period falls. For monthly records, the SQL view calculates the month-end date plus 21 days.

Official Order: https://enpf.co.sz/wp-content/uploads/2021/01/Order-of-1974.pdf

### Potential addition on unpaid contributions
Section 21(2) describes a potential 7.5% addition on unpaid contribution amounts for each month or part of a month after the due date, subject to its conditions and the Board's power to remit it. This project does not calculate legal penalties or determine liability.

## Detection rules

| Signal | Detection | Reason for review |
|---|---|---|
| Missing return | No monthly return after due date | Possible non-submission or ingestion gap |
| Declaration shortfall | Declared contribution more than 5% below payroll-derived expected amount | Possible under-declaration or reconciliation issue |
| Payment shortfall | Received amount more than 5% below expected after due date | Potential arrears |
| Late payment | A received date is after due date | Late-remittance trend |
| Late return | Return submission date is after due date | Delayed reporting trend |
| Registration review | Employer registration status is not ACTIVE | Verify registration status before enforcement decisions |
| Payroll mismatch | Declared contributory wages more than 5% below payroll records | Possible discrepancy |
| Headcount drop | Eligible employee count falls by more than 30% month-on-month | Change requiring explanation |
| Payroll spike | Gross payroll exceeds the previous six-period average by more than 75% | Unusual change requiring payroll evidence |

The 5% tolerance and risk weights are portfolio assumptions, not ENPF policy thresholds. They should be calibrated against authorised operational evidence and false-positive analysis.

## Risk score

- Missing return: 30 points
- Declaration shortfall: 30 points
- Payment shortfall: 35 points
- Late payment: 25 points
- Payroll mismatch: 25 points
- Headcount drop: 15 points

The score is capped at 100. High risk is 60+, medium 30–59 and low 0–29. This is a prioritisation score, not a fraud probability or legal conclusion.

## Evaluation discipline

The generator writes ground_truth_scenarios.csv separately. Use it offline to assess precision, recall and false-positive rates. Do not feed those labels into SQL detection, DAX features or the operational Power BI model; that would leak the answer into the detector.

## Privacy and security

Synthetic IDs and employer names are used. Do not substitute real employee information without written authority, a defined purpose, access restrictions, appropriate retention and a secure approved environment. Use read-only reporting access and never expose administrator credentials in PBIX or Excel files.
