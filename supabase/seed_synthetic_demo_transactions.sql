-- Sikhwama synthetic demo dataset
-- Run after schema.sql. This script inserts 5,000 simulated SZL transactions.
-- It does not create auth users and does not write to the real account tables.
-- The planted anomalies are simulation labels, not evidence of actual fraud.

with base as (
  select
    n,
    case when n % 20 = 0 then ((n / 20) - 1) % 5 else null end as anomaly_bucket,
    case when n % 20 = 0 then ((n / 20) - 2) / 5 else null end as velocity_group
  from generate_series(1, 5000) as g(n)
),
shaped as (
  select
    n,
    anomaly_bucket,
    velocity_group,
    case
      when anomaly_bucket = 1 then 81 + (velocity_group % 5)
      else ((n * 37 + 11) % 100) + 1
    end as member_number,
    case
      when anomaly_bucket = 0 then 350000 + ((n * 7919) % 450000)
      when anomaly_bucket = 1 then 2500 + ((n * 17) % 5000)
      when anomaly_bucket = 2 then 12500
      when anomaly_bucket = 3 then 2000 + ((n * 7919) % 12000)
      when anomaly_bucket = 4 then 75000 + ((n * 1237) % 150000)
      else 3000 + ((n * 7919) % 28000)
    end as amount_cents,
    case anomaly_bucket
      when 0 then 'HIGH_VALUE'
      when 1 then 'VELOCITY_BURST'
      when 2 then 'REPEATED_AMOUNT'
      when 3 then 'UNUSUAL_HOUR'
      when 4 then 'BEHAVIOUR_SHIFT'
      else null
    end as anomaly_type,
    case
      when anomaly_bucket = 0 then 'Amount deliberately far above the normal simulated contribution range.'
      when anomaly_bucket = 1 then 'Part of a planted burst: this synthetic member contributes repeatedly within 45 minutes.'
      when anomaly_bucket = 2 then 'Part of a planted repeated fixed-amount pattern.'
      when anomaly_bucket = 3 then 'Timestamp deliberately placed between 01:00 and 04:59 UTC.'
      when anomaly_bucket = 4 then 'Amount deliberately shifted above this synthetic member''s usual contribution range.'
      else null
    end as scenario_note
  from base
),
timed as (
  select
    *,
    case
      when anomaly_bucket = 1 then
        timestamptz '2026-11-12 08:00:00+00'
        + ((velocity_group / 5) * 300 + (velocity_group % 5) * 10) * interval '1 second'
      when anomaly_bucket = 3 then
        timestamptz '2025-12-08 00:00:00+00'
        + ((n * 47) % 365) * interval '1 day'
        + (3600 + ((n * 97) % 14400)) * interval '1 second'
      else
        timestamptz '2025-12-08 00:00:00+00'
        + ((n * 47) % 365) * interval '1 day'
        + (25200 + ((n * 911) % 50400)) * interval '1 second'
    end as event_time
  from shaped
)
insert into public.synthetic_demo_transactions (
  transaction_id, synthetic_user_id, created_at, amount_cents, currency,
  channel, status, is_synthetic, is_planted_anomaly, anomaly_type, scenario_note
)
select
  'SYN-TXN-' || lpad(n::text, 6, '0'),
  'SYN-MEMBER-' || lpad(member_number::text, 3, '0'),
  event_time,
  amount_cents,
  'SZL',
  (array['MOBILE_APP','USSD','MOBILE_MONEY','BANK_TRANSFER'])[(n % 4) + 1],
  case when n % 97 = 0 then 'REVERSED'
       when n % 43 = 0 then 'PENDING'
       else 'COMPLETED' end,
  true,
  anomaly_type is not null,
  anomaly_type,
  scenario_note
from timed
on conflict (transaction_id) do nothing;

-- Keep the burst examples split across synthetic members while retaining 100 labels.
update public.synthetic_demo_transactions
set synthetic_user_id = 'SYN-MEMBER-092'
where synthetic_user_id = 'SYN-MEMBER-085'
  and anomaly_type = 'VELOCITY_BURST';
