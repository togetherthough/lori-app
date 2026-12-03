-- Hide who filed a report and where they were standing.
--
-- `reports.user_id` identifies the reporter and `reports.filing_location` is their position
-- when they filed it. Other users must not see either.
--
-- * The `reports` table itself: each user can read and insert only their own rows.
-- * `public_reports` view: every signed-in user can read all reports, without
--   `user_id` and `filing_location`. The map reads from this view.
-- The Edge Functions use the service-role key and the trigger runs as SECURITY DEFINER,
-- so notifications are unaffected.

alter table public.reports enable row level security;

-- Replace whatever policies exist (older projects may have a "read all" policy).
do $$
declare
  pol record;
begin
  for pol in
    select policyname from pg_policies
    where schemaname = 'public' and tablename = 'reports'
  loop
    execute format('drop policy %I on public.reports', pol.policyname);
  end loop;
end $$;

create policy "Users can read own reports"
  on public.reports for select
  to authenticated
  using (auth.uid() = user_id);

create policy "Users can insert own reports"
  on public.reports for insert
  to authenticated
  with check (auth.uid() = user_id);

revoke all on public.reports from anon;

-- Runs with the view owner's rights (security_invoker = false), so it can show every
-- row while exposing only the columns listed here.
drop view if exists public.public_reports;
create view public.public_reports
with (security_invoker = false)
as
select
  id,
  type,
  description,
  "timestamp",
  status,
  categories,
  incident_location,
  person_involved,
  report_to,
  event_timestamp
from public.reports;

revoke all on public.public_reports from public, anon;
grant select on public.public_reports to authenticated;
