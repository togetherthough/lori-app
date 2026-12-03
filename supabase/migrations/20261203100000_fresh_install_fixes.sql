-- Fixes needed for `supabase db push` to produce a working backend on a fresh project.
-- Safe to run on existing databases: every step is idempotent or guarded.

-- 1. favourite_places.user_id -> profiles.id
--    (20250713133000 is skipped on fresh databases because `profiles` did not exist yet.)
do $$
begin
  if not exists (
    select 1
    from information_schema.table_constraints tc
    join information_schema.constraint_column_usage ccu
      on ccu.constraint_name = tc.constraint_name
     and ccu.constraint_schema = tc.constraint_schema
    where tc.table_schema = 'public'
      and tc.table_name = 'favourite_places'
      and tc.constraint_name = 'favourite_places_user_id_fkey'
      and ccu.table_name = 'profiles'
  ) then
    alter table public.favourite_places
      drop constraint if exists favourite_places_user_id_fkey;
    alter table public.favourite_places
      add constraint favourite_places_user_id_fkey
      foreign key (user_id) references public.profiles (id) on delete cascade;
  end if;
end $$;

-- 2. Notification trigger: read the project URL from Supabase Vault instead of a
--    hardcoded placeholder. Set it once per project (SQL editor):
--
--      select vault.create_secret('https://<your-project-ref>.supabase.co', 'project_url');
--
--    Only replaced while the function still holds the 'your-project-ref' placeholder,
--    so databases where the URL was already edited by hand keep working unchanged.
do $$
begin
  if not exists (
    select 1 from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname = 'handle_new_report_for_notification'
      and pg_get_functiondef(p.oid) not like '%your-project-ref%'
  ) then
    execute $fn$
      create or replace function public.handle_new_report_for_notification()
      returns trigger
      language plpgsql
      security definer
      set search_path = public
      as $body$
      declare
        project_url text;
        request_id bigint;
      begin
        select decrypted_secret into project_url
        from vault.decrypted_secrets
        where name = 'project_url'
        limit 1;

        if project_url is null then
          insert into public.notification_trigger_logs (log_message, metadata)
          values ('Vault secret project_url is not set; skipping notification.',
                  jsonb_build_object('report_id', new.id));
          return new;
        end if;

        begin
          select net.http_post(
            url  := rtrim(project_url, '/') || '/functions/v1/send-proximity-notification',
            body := row_to_json(new)::jsonb
          ) into request_id;

          insert into public.notification_trigger_logs (log_message, metadata)
          values ('Successfully called http_post.', jsonb_build_object('request_id', request_id));
        exception
          when others then
            insert into public.notification_trigger_logs (log_message, metadata)
            values ('Error during http_post.', jsonb_build_object('error_message', SQLERRM));
        end;

        return new;
      end;
      $body$;
    $fn$;
  end if;
end $$;

drop trigger if exists on_new_report on public.reports;
create trigger on_new_report
  after insert on public.reports
  for each row execute function public.handle_new_report_for_notification();
