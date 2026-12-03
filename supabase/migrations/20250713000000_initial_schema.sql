-- Baseline schema for a fresh Supabase project.
-- The `reports` and `favourite_places` tables were first created in the dashboard,
-- so the later migrations assume they already exist. This migration creates them
-- (and enables PostGIS) so `supabase db push` works on a brand-new project.
-- Every statement is guarded, so it is a no-op on databases that already have these tables.

create extension if not exists postgis with schema extensions;

do $$
begin
  if not exists (
    select 1 from information_schema.tables
    where table_schema = 'public' and table_name = 'reports'
  ) then
    create table public.reports (
      id uuid primary key default gen_random_uuid(),
      user_id uuid references auth.users (id) on delete set null,
      type text not null,
      description text,
      "timestamp" timestamptz not null default now(),
      status text not null default 'submitted',
      categories text[] not null default '{}',
      incident_location extensions.geography(Point, 4326),
      filing_location extensions.geography(Point, 4326),
      person_involved text,
      report_to text,
      event_timestamp timestamptz,
      created_at timestamptz not null default now()
    );

    alter table public.reports enable row level security;

    -- Users read only their own rows here. Everyone else's reports are shown through the
    -- public_reports view (20261203110000), which hides user_id and filing_location.
    create policy "Users can read own reports"
      on public.reports for select
      to authenticated
      using (auth.uid() = user_id);

    -- Users can only file reports as themselves.
    create policy "Users can insert own reports"
      on public.reports for insert
      to authenticated
      with check (auth.uid() = user_id);
  end if;

  if not exists (
    select 1 from information_schema.tables
    where table_schema = 'public' and table_name = 'favourite_places'
  ) then
    create table public.favourite_places (
      id uuid primary key default gen_random_uuid(),
      -- Re-pointed at public.profiles(id) by a later migration.
      user_id uuid not null references auth.users (id) on delete cascade,
      name text not null,
      address text,
      location extensions.geography(Point, 4326),
      created_at timestamptz not null default now()
    );

    alter table public.favourite_places enable row level security;

    create policy "Users manage own favourite places"
      on public.favourite_places for all
      to authenticated
      using (auth.uid() = user_id)
      with check (auth.uid() = user_id);
  end if;
end $$;
