# Excel compliance reporting guide

Excel connects to the same PostgreSQL reporting views as Power BI. Use it for detailed reconciliation schedules, audit evidence and management reports.

## Connect

1. Open Excel → Data → Get Data → From Database → From PostgreSQL Database.
2. Enter the Session Pooler host and port shown in your separate Supabase portfolio project's Connect dialog.
3. Enter database name postgres and authenticate with a dedicated read-only database login.
4. Select schema enpf_demo and load employer_monthly_compliance, employer_risk_profiles, risk_alerts and inspection_worklist.
5. Load each query as a table. Use Data → Refresh All to update imported tables.

Never put a service-role key, database administrator password or private connection string inside a workbook shared with others.

## Suggested workbook sheets

### Management Summary
Use PivotTables, GETPIVOTDATA or SUMIFS for expected contributions, payments received, outstanding balance, employers monitored, high / medium / low risk, return submission rate and on-time full-payment rate.

### Monthly Reconciliation
Include employer, contribution month, expected employee count, declared employee count, expected wages, declared wages, expected contribution, declared contribution, actual payment, outstanding amount, due date and last payment date.

Example Excel table formulas:
- Declaration variance: =[@[Expected total contribution]]-[@[Declared total contribution]]
- Cash shortfall: =MAX(0,[@[Expected total contribution]]-[@[Total paid]])
- Days overdue: =MAX(0,TODAY()-[@[Due date]])

Adapt the formula names to the imported column headers.

### Exceptions
Filter the Alerts table by alert_code and risk_tier. Add slicers for period, sector and region. Highlight high-risk rows and outstanding balances using conditional formatting.

### Inspection Worklist
Sort risk score descending, then outstanding amount descending, then oldest due date. This is prioritisation support only. An authorised compliance officer must examine evidence and context before deciding whether an inspection is appropriate.

### Data Quality
Check missing employer IDs, duplicate payroll keys, negative or implausible wages, missing periods, returns without payroll and payments without matching returns. Document corrections instead of silently deleting records.

## Management report narrative

Each monthly pack should include the reporting period and refresh timestamp, employer population, return completeness, expected versus received contributions, outstanding amounts, top exception categories, change from the previous month, recommended cases for human review, actions, and data limitations.

Use wording such as "potential exception", "requires verification" and "priority for review". Do not label an employer fraudulent based only on an automated indicator.
