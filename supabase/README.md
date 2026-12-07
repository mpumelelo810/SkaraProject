# Sikhwama Supabase

Dedicated project: zqxnxflsbcfacdskfbfz (Free plan).

Hosted migration: create_demo_savings. schema.sql is a snapshot for an empty project, not a CLI migration.

Tables: savings_goals (one goal per user) and demo_contributions (append-only for clients), referencing auth.users. Amounts are positive integer cents. Both enable RLS and remain private to each signed-in user. The separate synthetic_demo_transactions table contains only clearly labelled simulated data, has no auth.users foreign key, and is publicly readable but not browser-writable under RLS. It holds 5,000 rows across 100 synthetic member labels, including 250 planted anomalies (50 per anomaly type). Re-create the data with seed_synthetic_demo_transactions.sql.

Rollback-only tests confirmed own insertion/read, rejected cross-user insertion and hidden cross-user reads. Security advisors returned no findings. Test users/records were rolled back. Signup/email confirmation has not been tested end-to-end; configure confirmation redirects and email delivery before public use. These are simulated amounts, never funds.

Django remains on SQLite. No legacy user data was copied.
