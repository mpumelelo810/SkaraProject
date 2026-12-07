let
    // Use the same PostgreSQL server/database and read-only login.
    Server = "YOUR_SESSION_POOLER_HOST:5432",
    Database = "postgres",
    Source = PostgreSQL.Database(Server, Database, [CreateNavigationProperties = true]),
    Alerts = Source{[Schema = "enpf_demo", Item = "risk_alerts"]}[Data],
    Types = Table.TransformColumnTypes(Alerts, {
        {"contribution_month", type date},
        {"due_date", type date},
        {"risk_score", Int64.Type},
        {"outstanding_amount", Currency.Type}
    })
in
    Types
