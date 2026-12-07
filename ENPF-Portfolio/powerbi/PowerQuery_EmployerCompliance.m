let
    // Replace with exact Session Pooler host and port from your portfolio Supabase project.
    Server = "YOUR_SESSION_POOLER_HOST:5432",
    Database = "postgres",
    Source = PostgreSQL.Database(Server, Database, [CreateNavigationProperties = true]),
    Compliance = Source{[Schema = "enpf_demo", Item = "employer_monthly_compliance"]}[Data],
    Types = Table.TransformColumnTypes(Compliance, {
        {"contribution_month", type date},
        {"due_date", type date},
        {"expected_employee_count", Int64.Type},
        {"expected_contributory_wages", Currency.Type},
        {"expected_total_contribution", Currency.Type},
        {"expected_employer_share", Currency.Type},
        {"expected_employee_share", Currency.Type},
        {"declared_employee_count", Int64.Type},
        {"declared_contributory_wages", Currency.Type},
        {"declared_total_contribution", Currency.Type},
        {"total_paid", Currency.Type},
        {"outstanding_amount", Currency.Type},
        {"return_submitted", type logical}
    })
in
    Types
