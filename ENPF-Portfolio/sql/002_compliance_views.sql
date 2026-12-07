-- Reporting views execute with the caller's privileges.
create or replace view enpf_demo.employer_monthly_compliance
with (security_invoker = true)
as
with payroll as (
    select
        p.employer_id,
        p.contribution_month,
        count(*) filter (where p.eligible_employee) as expected_employee_count,
        round(sum(least(p.gross_wages, cfg.wage_ceiling))
            filter (where p.eligible_employee), 2) as expected_contributory_wages,
        round(sum(p.gross_wages) filter (where p.eligible_employee), 2) as gross_payroll_total,
        max(cfg.due_days_after_month_end) as due_days_after_month_end,
        round(sum(least(p.gross_wages, cfg.wage_ceiling) *
            (cfg.employer_rate + cfg.employee_rate))
            filter (where p.eligible_employee), 2) as expected_total_contribution,
        round(sum(least(p.gross_wages, cfg.wage_ceiling) * cfg.employer_rate)
            filter (where p.eligible_employee), 2) as expected_employer_share,
        round(sum(least(p.gross_wages, cfg.wage_ceiling) * cfg.employee_rate)
            filter (where p.eligible_employee), 2) as expected_employee_share
    from enpf_demo.payroll_records p
    join enpf_demo.compliance_rule_config cfg
      on cfg.effective_year = extract(year from p.contribution_month)::smallint
     and cfg.is_operationally_confirmed = true
    group by p.employer_id, p.contribution_month
),
payments as (
    select
        employer_id,
        contribution_month,
        round(sum(amount_paid) filter (where payment_status = 'RECEIVED'), 2) as total_paid,
        max(received_date) filter (where payment_status = 'RECEIVED') as last_payment_date,
        count(*) filter (where payment_status = 'RECEIVED') as payment_count
    from enpf_demo.employer_payments
    group by employer_id, contribution_month
),
base as (
    select
        e.employer_id, e.employer_name, e.sector, e.region, e.registration_status,
        p.contribution_month, p.expected_employee_count,
        p.expected_contributory_wages, p.expected_total_contribution,
        p.expected_employer_share, p.expected_employee_share,
        (r.return_id is not null) as return_submitted,
        r.declared_employee_count, r.declared_contributory_wages,
        r.declared_total_contribution, r.submitted_at as return_submitted_date,
        pay.total_paid, pay.last_payment_date,
        coalesce(pay.payment_count, 0) as payment_count,
        ((p.contribution_month + interval '1 month')::date - 1
            + p.due_days_after_month_end) as due_date,
        greatest(coalesce(p.expected_total_contribution, 0) -
                 coalesce(pay.total_paid, 0), 0)::numeric(14,2) as outstanding_amount
    from payroll p
    join enpf_demo.employers e on e.employer_id = p.employer_id
    left join enpf_demo.employer_returns r
      on r.employer_id = p.employer_id and r.contribution_month = p.contribution_month
    left join payments pay
      on pay.employer_id = p.employer_id and pay.contribution_month = p.contribution_month
)
select *,
    case
      when not return_submitted and current_date > due_date then 'MISSING_RETURN'
      when declared_total_contribution < expected_total_contribution * 0.95 then 'DECLARATION_SHORTFALL'
      when last_payment_date > due_date then 'PAID_LATE'
      when current_date > due_date and coalesce(total_paid,0) < expected_total_contribution * 0.95 then 'PAYMENT_SHORTFALL'
      else 'NO_CURRENT_EXCEPTION'
    end as primary_exception,
    case
      when current_date <= due_date then 'NOT_YET_DUE'
      when coalesce(total_paid,0) >= expected_total_contribution * 0.95
           and last_payment_date <= due_date then 'PAID_ON_TIME'
      when coalesce(total_paid,0) >= expected_total_contribution * 0.95
           and last_payment_date > due_date then 'PAID_LATE'
      when coalesce(total_paid,0) > 0 then 'PARTIALLY_PAID'
      else 'UNPAID'
    end as payment_monitoring_status
from base;

create or replace view enpf_demo.employer_risk_profiles
with (security_invoker = true)
as
with trend as (
    select c.*,
        lag(expected_employee_count) over
          (partition by employer_id order by contribution_month) as prior_employee_count,
        avg(gross_payroll_total) over
          (partition by employer_id order by contribution_month
           rows between 6 preceding and 1 preceding) as prior_avg_gross_payroll
    from enpf_demo.employer_monthly_compliance c
),
flags as (
    select *,
        (not return_submitted and current_date > due_date) as flag_missing_return,
        (return_submitted and declared_total_contribution < expected_total_contribution * 0.95) as flag_declaration_shortfall,
        (current_date > due_date and coalesce(total_paid,0) < expected_total_contribution * 0.95) as flag_payment_shortfall,
        (last_payment_date > due_date) as flag_late_payment,
        (return_submitted and return_submitted_date > due_date) as flag_late_return,
        (registration_status <> 'ACTIVE') as flag_registration_pending,
        (return_submitted and declared_contributory_wages < expected_contributory_wages * 0.95) as flag_payroll_mismatch,
        (prior_employee_count is not null and prior_employee_count > 0
          and expected_employee_count < prior_employee_count * 0.70) as flag_headcount_drop,
        (prior_avg_gross_payroll is not null and prior_avg_gross_payroll > 0
          and gross_payroll_total > prior_avg_gross_payroll * 1.75) as flag_payroll_spike
    from trend
),
scored as (
    select *,
        least(100,
            (case when flag_missing_return then 30 else 0 end) +
            (case when flag_declaration_shortfall then 30 else 0 end) +
            (case when flag_payment_shortfall then 35 else 0 end) +
            (case when flag_late_payment then 25 else 0 end) +
            (case when flag_late_return then 20 else 0 end) +
            (case when flag_registration_pending then 15 else 0 end) +
            (case when flag_payroll_mismatch then 25 else 0 end) +
            (case when flag_headcount_drop then 15 else 0 end) +
            (case when flag_payroll_spike then 20 else 0 end)
        )::integer as risk_score
    from flags
)
select *,
    case when risk_score >= 60 then 'HIGH'
         when risk_score >= 30 then 'MEDIUM'
         else 'LOW' end as risk_tier,
    concat_ws(', ',
        case when flag_missing_return then 'Missing return' end,
        case when flag_declaration_shortfall then 'Declared contribution below expected' end,
        case when flag_payment_shortfall then 'Payment shortfall after due date' end,
        case when flag_late_payment then 'Payment received after due date' end,
        case when flag_late_return then 'Return submitted after due date' end,
        case when flag_registration_pending then 'Employer registration requires verification' end,
        case when flag_payroll_mismatch then 'Declared payroll below payroll records' end,
        case when flag_headcount_drop then 'Employee count decreased materially' end,
        case when flag_payroll_spike then 'Gross payroll increased sharply versus recent history' end
    ) as risk_reasons
from scored;

create or replace view enpf_demo.risk_alerts
with (security_invoker = true)
as
select employer_id, employer_name, sector, region, contribution_month,
       due_date, risk_score, risk_tier, 'MISSING_RETURN'::text as alert_code,
       'Monthly return was not recorded by the due date.'::text as alert_description,
       outstanding_amount
from enpf_demo.employer_risk_profiles where flag_missing_return
union all
select employer_id, employer_name, sector, region, contribution_month,
       due_date, risk_score, risk_tier, 'DECLARATION_SHORTFALL',
       'Declared contributions are more than 5% below payroll-derived expected contributions.',
       outstanding_amount
from enpf_demo.employer_risk_profiles where flag_declaration_shortfall
union all
select employer_id, employer_name, sector, region, contribution_month,
       due_date, risk_score, risk_tier, 'PAYMENT_SHORTFALL',
       'Payments received are more than 5% below expected contributions after the due date.',
       outstanding_amount
from enpf_demo.employer_risk_profiles where flag_payment_shortfall
union all
select employer_id, employer_name, sector, region, contribution_month,
       due_date, risk_score, risk_tier, 'LATE_PAYMENT',
       'A received payment was recorded after the due date.',
       outstanding_amount
from enpf_demo.employer_risk_profiles where flag_late_payment
union all
select employer_id, employer_name, sector, region, contribution_month,
       due_date, risk_score, risk_tier, 'LATE_RETURN',
       'Employer return was recorded after the monitoring due date.',
       outstanding_amount
from enpf_demo.employer_risk_profiles where flag_late_return
union all
select employer_id, employer_name, sector, region, contribution_month,
       due_date, risk_score, risk_tier, 'REGISTRATION_REVIEW',
       'Employer registration status is not active and requires verification.',
       outstanding_amount
from enpf_demo.employer_risk_profiles where flag_registration_pending
union all
select employer_id, employer_name, sector, region, contribution_month,
       due_date, risk_score, risk_tier, 'PAYROLL_MISMATCH',
       'Declared contributory wages are more than 5% below payroll-derived wages.',
       outstanding_amount
from enpf_demo.employer_risk_profiles where flag_payroll_mismatch
union all
select employer_id, employer_name, sector, region, contribution_month,
       due_date, risk_score, risk_tier, 'HEADCOUNT_DROP',
       'Eligible employee count decreased by more than 30% compared with the prior month.',
       outstanding_amount
from enpf_demo.employer_risk_profiles where flag_headcount_drop
union all
select employer_id, employer_name, sector, region, contribution_month,
       due_date, risk_score, risk_tier, 'PAYROLL_SPIKE',
       'Gross payroll increased sharply versus the prior six-period average; verify supporting records.',
       outstanding_amount
from enpf_demo.employer_risk_profiles where flag_payroll_spike;

create or replace view enpf_demo.inspection_worklist
with (security_invoker = true)
as
select employer_id, employer_name, sector, region, contribution_month,
       due_date, risk_score, risk_tier, risk_reasons,
       expected_total_contribution, total_paid, outstanding_amount,
       expected_employee_count, declared_employee_count,
       return_submitted, last_payment_date, payment_monitoring_status
from enpf_demo.employer_risk_profiles
where risk_score > 0
order by risk_score desc, outstanding_amount desc, contribution_month desc;

grant select on enpf_demo.employer_monthly_compliance,
    enpf_demo.employer_risk_profiles, enpf_demo.risk_alerts,
    enpf_demo.inspection_worklist to enpf_bi_reader;
