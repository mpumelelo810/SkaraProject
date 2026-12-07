# ENPF Employer Compliance & Risk Analytics Portfolio

![ENPF Portfolio Checks](https://github.com/mpumelelo810/SkaraProject/actions/workflows/enpf-portfolio.yml/badge.svg)

An independent synthetic-data portfolio project demonstrating how a compliance analyst can monitor employer registration, reconcile payroll and statutory contributions, identify exceptions, prioritise employer reviews, and communicate findings through Power BI and Excel.

> **Important:** This is an educational portfolio project. It is not developed, endorsed, or operated by ENPF. All employer, employee, payroll, return, payment and case information generated here is fictional. It is not official ENPF data, legal advice, a determination of liability, or proof of fraud.

## Business problem

A provident-fund compliance team needs to know which employers submit returns, whether declared payroll and contributions reconcile to employee-level payroll, whether contributions are paid in full and on time, which employers show recurring risk, and which cases should be prioritised for human review.

## Architecture

1. Supabase PostgreSQL — isolated schema named enpf_demo for synthetic employer, payroll, return, payment and investigation data.
2. SQL reporting layer — effective-dated contribution rules, expected contribution calculations, monthly reconciliation, risk alerts and inspection worklist.
3. Python — reproducible fictional data generation and independent detection QA.
4. Power BI Desktop — PostgreSQL connection to reporting views, monitoring KPIs and interactive reports.
5. Excel — reconciliation schedules, exception analysis, PivotTables and management reporting.

The SQL scripts are not applied to Sikhwama or any existing production tables. They are intended for a dedicated portfolio Supabase project or a separately approved isolated schema. No credentials are stored here.

## Eswatini reference assumptions

ENPF's public notice lists statutory wage ceilings of E4,000 (2025), E4,300 (2026), E4,600 (2027), E4,900 (2028) and E5,200 (2029). The notice states that the 2026 maximum is E430 per employee, split E215:E215. This model represents that as a 10% total contribution rate split 5% employer and 5% employee. Confirm current rates, shares, eligibility and effective dates against the official instruments before any real compliance use.

Section 14(3) of the SNPF Order, 1974 provides a deadline within 21 days after the end of the month in which the last day of the relevant contribution period falls. Section 21(2) describes a potential 7.5% addition on unpaid contributions per month or part-month after the due date, subject to its conditions and possible remission. This project flags overdue amounts; it does not calculate or assess legal penalties.

Official references:
- ENPF public notice: https://enpf.co.sz/
- SNPF Order No. 23 of 1974: https://enpf.co.sz/wp-content/uploads/2021/01/Order-of-1974.pdf
- Employer information: https://enpf.co.sz/employers/
- Documents and forms: https://enpf.co.sz/documents-forms/

The generator covers January 2025 through October 2026. Normal synthetic payments are dated on or before the due date; planted late-payment scenarios are dated after it. Later years are included in the rules table as published ceiling references, but the SQL views exclude unconfirmed rule years until an authorised reviewer verifies the rate and marks the rule operationally confirmed.

## Repository structure

~~~text
ENPF-Portfolio/
├── README.md
├── .env.example
├── .gitignore
├── requirements.txt
├── sql/
│   ├── 001_schema_and_rules.sql
│   └── 002_compliance_views.sql
├── src/
│   ├── generate_synthetic_data.py
│   ├── detect_compliance_risks.py
│   └── load_to_supabase.py
├── powerbi/
│   ├── PowerQuery_EmployerCompliance.m
│   ├── PowerQuery_RiskAlerts.m
│   └── Measures.dax
├── excel/Excel_Reporting_Guide.md
├── docs/Methodology_and_Compliance_Notes.md
└── tests/test_detection.py
~~~

## Quick start

### Generate fictional records locally

From this folder:

~~~bash
python -m venv .venv
# Windows PowerShell:
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
python src/generate_synthetic_data.py
~~~

The generator creates CSV files in data/generated/: employers, payroll records, monthly employer returns, employer payments, and a separate ground-truth scenarios file. Ground truth is for evaluation only; never use it as a detection feature.

### Create the database schema

Use a dedicated portfolio Supabase project. Run sql/001_schema_and_rules.sql, then sql/002_compliance_views.sql. Review each script before running it. These scripts create an isolated enpf_demo schema; they do not modify Sikhwama tables.

Create a dedicated loader login and grant it membership in the enpf_data_loader role only while loading the synthetic CSVs. Create a separate read-only login and grant it membership in the enpf_bi_reader role for Power BI / Excel. Do not use the administrator account for business intelligence. The BI role does not receive access to the ground-truth table or investigation case notes.

### Load the generated records

Copy .env.example to .env, set SUPABASE_DB_URL locally, then run:

~~~bash
python src/load_to_supabase.py
~~~

The loader inserts records only and skips conflicting keys. It never truncates or deletes records. Never commit the .env file or connection string.

### Connect Power BI Desktop

Use Get Data → PostgreSQL database. Enter the exact host and port from the portfolio project's Supabase Session Pooler connection details, database name postgres and the dedicated read-only login. Use the M queries under powerbi/ to select the employer_risk_profiles and risk_alerts views.

Use DirectQuery for a monitoring-style report where supported. Automatic page refresh is periodic polling, not instant push streaming. Use Import with scheduled refresh where DirectQuery is unsuitable.

### Connect Excel

Use Data → Get Data → From Database → From PostgreSQL database. Import the same views. Refresh All updates the imported tables. See excel/Excel_Reporting_Guide.md.

### Run tests

~~~bash
python -m unittest discover -s tests -v
~~~

## Recommended Power BI pages

1. Management Overview — employers monitored, expected / received contributions, outstanding amounts, risk distribution and trends.
2. Contribution Reconciliation — payroll-derived obligation versus declared returns and actual cash received.
3. Employer Risk Profiles — recurring indicators, risk reasons and historical movement.
4. Inspection Worklist — high-risk employer periods, evidence gaps, amount and ageing for human triage.

Suggested slicers: contribution month, region, sector, registration status and risk tier.

## Detection rules

The model checks missing returns after the due date, declared contribution shortfalls, overdue underpayments, late returns, late payments, registration status requiring verification, payroll/return wage mismatches, gross-payroll spikes and material month-on-month headcount decreases.

The risk score is an explainable prioritisation aid, not a fraud probability or legal conclusion. The 5% tolerances and score weights are demonstration assumptions that should be calibrated with operational evidence and false-positive analysis.

## Security and data handling

- Use synthetic data only. No real member names, identity numbers, bank accounts or payment references.
- Keep this in a separate Supabase project or isolated schema.
- Use a dedicated read-only BI database role.
- Never place a service-role key or administrator password in a workbook, PBIX, Power Query file or public report.
- Keep credentials in local ignored .env files.
- Do not expose the private portfolio schema through Supabase's public Data API.
- Real data requires proper authorisation, minimisation, masking, access control, retention rules and a secure approved environment.

## Current status

This folder contains the GitHub project source and implementation instructions. The SQL has not been executed in any Supabase project; the data generator and loader have not been run; Power BI and Excel have not yet been connected on a local computer; no PBIX file is included. Those are the next setup and verification steps.

## Skills demonstrated

Excel-based financial reconciliation, SQL data modelling, Power BI dashboards, data quality checks, explainable risk detection, case prioritisation and clear documentation of assumptions and limitations.
