-- ENPF Compliance Analytics portfolio schema.
-- Run only in a dedicated portfolio Supabase project, or after explicit
-- approval to add this separate schema to an existing project.
-- This script does not touch public/auth tables or Sikhwama tables.

create schema if not exists enpf_demo;
revoke all on schema enpf_demo from public, anon, authenticated;

create table if not exists enpf_demo.compliance_rule_config (
    effective_year smallint primary key,
    wage_ceiling numeric(12,2) not null check (wage_ceiling > 0),
    employer_rate numeric(6,5) not null check (employer_rate between 0 and 1),
    employee_rate numeric(6,5) not null check (employee_rate between 0 and 1),
    due_days_after_month_end smallint not null default 21,
    source_note text not null,
    verified_on date,
    is_operationally_confirmed boolean not null default false
);

insert into enpf_demo.compliance_rule_config
    (effective_year, wage_ceiling, employer_rate, employee_rate,
     due_days_after_month_end, source_note, verified_on, is_operationally_confirmed)
values
    (2025, 4000, 0.05, 0.05, 21, 'ENPF notice: E4,000 ceiling in 2025; E400 maximum total split E200:E200.', current_date, true),
    (2026, 4300, 0.05, 0.05, 21, 'ENPF notice: E4,300 ceiling in 2026; E430 maximum total split E215:E215.', current_date, true),
    (2027, 4600, 0.05, 0.05, 21, 'ENPF notice: E4,600 ceiling for 2027. Verify current rate/share before operational use.', current_date, false),
    (2028, 4900, 0.05, 0.05, 21, 'Published ceiling; operational rate/share requires confirmation.', current_date, false),
    (2029, 5200, 0.05, 0.05, 21, 'Published ceiling; operational rate/share requires confirmation.', current_date, false)
on conflict (effective_year) do nothing;

create table if not exists enpf_demo.employers (
    employer_id text primary key,
    employer_name text not null,
    sector text not null,
    region text not null,
    registration_date date not null,
    registration_status text not null check (registration_status in ('ACTIVE','PENDING','INACTIVE')),
    created_at timestamptz not null default now()
);

create table if not exists enpf_demo.payroll_records (
    payroll_id text primary key,
    employer_id text not null references enpf_demo.employers(employer_id),
    employee_ref text not null,
    contribution_month date not null,
    gross_wages numeric(12,2) not null check (gross_wages >= 0),
    eligible_employee boolean not null default true,
    payroll_submitted_at timestamptz not null,
    unique (employer_id, employee_ref, contribution_month),
    check (extract(day from contribution_month) = 1)
);

create table if not exists enpf_demo.employer_returns (
    return_id text primary key,
    employer_id text not null references enpf_demo.employers(employer_id),
    contribution_month date not null,
    declared_employee_count integer not null check (declared_employee_count >= 0),
    declared_contributory_wages numeric(14,2) not null check (declared_contributory_wages >= 0),
    declared_total_contribution numeric(14,2) not null check (declared_total_contribution >= 0),
    submitted_at date not null,
    return_status text not null default 'SUBMITTED' check (return_status in ('SUBMITTED','AMENDED')),
    unique (employer_id, contribution_month),
    check (extract(day from contribution_month) = 1)
);

create table if not exists enpf_demo.employer_payments (
    payment_id text primary key,
    employer_id text not null references enpf_demo.employers(employer_id),
    contribution_month date not null,
    amount_paid numeric(14,2) not null check (amount_paid >= 0),
    received_date date not null,
    payment_reference text not null,
    payment_status text not null default 'RECEIVED' check (payment_status in ('RECEIVED','REVERSED','PENDING')),
    check (extract(day from contribution_month) = 1)
);

-- Ground truth is only for evaluating the synthetic test data. Never use it
-- as an operational risk input or display it as an actual case finding.
create table if not exists enpf_demo.ground_truth_scenarios (
    employer_id text not null references enpf_demo.employers(employer_id),
    contribution_month date not null,
    scenario_code text not null,
    scenario_note text not null,
    primary key (employer_id, contribution_month, scenario_code)
);

create table if not exists enpf_demo.investigation_cases (
    case_id uuid primary key default gen_random_uuid(),
    employer_id text not null references enpf_demo.employers(employer_id),
    contribution_month date not null,
    alert_code text not null,
    case_status text not null default 'OPEN'
        check (case_status in ('OPEN','UNDER_REVIEW','CLEARED','ESCALATED','CLOSED')),
    assigned_to text,
    review_notes text,
    created_at timestamptz not null default now(),
    reviewed_at timestamptz,
    check (extract(day from contribution_month) = 1)
);

create index if not exists payroll_employer_month_idx
    on enpf_demo.payroll_records(employer_id, contribution_month);
create index if not exists returns_employer_month_idx
    on enpf_demo.employer_returns(employer_id, contribution_month);
create index if not exists payments_employer_month_idx
    on enpf_demo.employer_payments(employer_id, contribution_month);
create index if not exists cases_status_created_idx
    on enpf_demo.investigation_cases(case_status, created_at desc);

-- A non-login permission group. Create a dedicated LOGIN role securely in
-- your database administration workflow and grant it membership in this role.
do $$
begin
    if not exists (select 1 from pg_roles where rolname = 'enpf_bi_reader') then
        create role enpf_bi_reader nologin;
    end if;
end
$$;

do $
begin
    if not exists (select 1 from pg_roles where rolname = 'enpf_data_loader') then
        create role enpf_data_loader nologin;
    end if;
end
$;

grant usage on schema enpf_demo to enpf_bi_reader, enpf_data_loader;
grant select on enpf_demo.employers, enpf_demo.payroll_records,
    enpf_demo.employer_returns, enpf_demo.employer_payments,
    enpf_demo.compliance_rule_config to enpf_bi_reader;
grant insert on enpf_demo.employers, enpf_demo.payroll_records,
    enpf_demo.employer_returns, enpf_demo.employer_payments,
    enpf_demo.ground_truth_scenarios to enpf_data_loader;

-- RLS is enabled as defence in depth. BI group can read synthetic source data
-- only. No BI policy is created for ground_truth_scenarios or case notes.
alter table enpf_demo.employers enable row level security;
alter table enpf_demo.payroll_records enable row level security;
alter table enpf_demo.employer_returns enable row level security;
alter table enpf_demo.employer_payments enable row level security;
alter table enpf_demo.compliance_rule_config enable row level security;
alter table enpf_demo.ground_truth_scenarios enable row level security;
alter table enpf_demo.investigation_cases enable row level security;

drop policy if exists bi_read_employers on enpf_demo.employers;
create policy bi_read_employers on enpf_demo.employers
    for select to enpf_bi_reader using (true);
drop policy if exists bi_read_payroll on enpf_demo.payroll_records;
create policy bi_read_payroll on enpf_demo.payroll_records
    for select to enpf_bi_reader using (true);
drop policy if exists bi_read_returns on enpf_demo.employer_returns;
create policy bi_read_returns on enpf_demo.employer_returns
    for select to enpf_bi_reader using (true);
drop policy if exists bi_read_payments on enpf_demo.employer_payments;
create policy bi_read_payments on enpf_demo.employer_payments
    for select to enpf_bi_reader using (true);
drop policy if exists bi_read_rules on enpf_demo.compliance_rule_config;
create policy bi_read_rules on enpf_demo.compliance_rule_config
    for select to enpf_bi_reader using (true);

-- Data-loader group can insert synthetic rows. It cannot update/delete records.
drop policy if exists loader_insert_employers on enpf_demo.employers;
create policy loader_insert_employers on enpf_demo.employers
    for insert to enpf_data_loader with check (true);
drop policy if exists loader_insert_payroll on enpf_demo.payroll_records;
create policy loader_insert_payroll on enpf_demo.payroll_records
    for insert to enpf_data_loader with check (true);
drop policy if exists loader_insert_returns on enpf_demo.employer_returns;
create policy loader_insert_returns on enpf_demo.employer_returns
    for insert to enpf_data_loader with check (true);
drop policy if exists loader_insert_payments on enpf_demo.employer_payments;
create policy loader_insert_payments on enpf_demo.employer_payments
    for insert to enpf_data_loader with check (true);
drop policy if exists loader_insert_ground_truth on enpf_demo.ground_truth_scenarios;
create policy loader_insert_ground_truth on enpf_demo.ground_truth_scenarios
    for insert to enpf_data_loader with check (true);

-- Grant case management rights only if a separately authenticated review app
-- is implemented and its users/roles have been explicitly designed.
