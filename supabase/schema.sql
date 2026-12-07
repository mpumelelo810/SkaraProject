-- Snapshot of hosted migration create_demo_savings; apply only to an empty project.
create table public.savings_goals (
 user_id uuid primary key references auth.users(id) on delete cascade,
 target_cents integer not null check (target_cents between 1 and 100000000)
);
create table public.demo_contributions (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 amount_cents integer not null check (amount_cents between 1 and 10000000),
 created_at timestamptz not null default now()
);
create index demo_contributions_user_created_idx on public.demo_contributions(user_id,created_at desc);
alter table public.savings_goals enable row level security;
alter table public.demo_contributions enable row level security;
revoke all on public.savings_goals, public.demo_contributions from anon, authenticated;
grant select,insert,update on public.savings_goals to authenticated;
grant select,insert on public.demo_contributions to authenticated;
create policy goals_read on public.savings_goals for select to authenticated using ((select auth.uid())=user_id);
create policy goals_insert on public.savings_goals for insert to authenticated with check ((select auth.uid())=user_id);
create policy goals_update on public.savings_goals for update to authenticated using ((select auth.uid())=user_id) with check ((select auth.uid())=user_id);
create policy contributions_read on public.demo_contributions for select to authenticated using ((select auth.uid())=user_id);
create policy contributions_insert on public.demo_contributions for insert to authenticated with check ((select auth.uid())=user_id);
comment on table public.demo_contributions is 'Simulated amounts only; not a real financial ledger or payment record.';

-- Public read-only synthetic demo data. No records reference auth.users.
create table public.synthetic_demo_transactions (
 transaction_id text primary key,
 synthetic_user_id text not null,
 created_at timestamptz not null,
 amount_cents integer not null check (amount_cents between 100 and 10000000),
 currency text not null default 'SZL' check (currency = 'SZL'),
 channel text not null check (channel in ('MOBILE_APP','USSD','MOBILE_MONEY','BANK_TRANSFER')),
 status text not null check (status in ('COMPLETED','PENDING','REVERSED')),
 is_synthetic boolean not null default true check (is_synthetic = true),
 is_planted_anomaly boolean not null default false,
 anomaly_type text,
 scenario_note text,
 constraint synthetic_anomaly_label_consistency
   check (is_planted_anomaly = (anomaly_type is not null)),
 constraint synthetic_anomaly_type_allowed
   check (anomaly_type is null or anomaly_type in
     ('HIGH_VALUE','VELOCITY_BURST','REPEATED_AMOUNT','UNUSUAL_HOUR','BEHAVIOUR_SHIFT'))
);
create index synthetic_demo_created_at_idx
 on public.synthetic_demo_transactions (created_at desc);
create index synthetic_demo_member_idx
 on public.synthetic_demo_transactions (synthetic_user_id);
create index synthetic_demo_anomaly_idx
 on public.synthetic_demo_transactions (is_planted_anomaly, anomaly_type);
alter table public.synthetic_demo_transactions enable row level security;
revoke all on public.synthetic_demo_transactions from public;
grant select on public.synthetic_demo_transactions to anon, authenticated;
create policy synthetic_demo_public_read
 on public.synthetic_demo_transactions for select to anon, authenticated using (true);
comment on table public.synthetic_demo_transactions is
 'Synthetic portfolio/demo dataset only. Not real members, contributions, money, payments, or insurance activity. Planted anomalies are labelled simulation ground truth.';
