-- This migration re-installs a simplified and more robust trigger-based notification system,
-- replacing the non-functional webhook.

-- Step 1: Create the trigger function.
-- This function is called by the trigger and is responsible for calling the Edge Function.
create or replace function public.handle_new_report_for_notification()
returns trigger
language plpgsql
-- SECURITY DEFINER is required for the function to have permissions to use pg_net.
security definer
set search_path = public
as $$
declare
  -- The URL for our Edge Function.
  edge_function_url text := 'https://your-project-ref.supabase.co/functions/v1/send-proximity-notification';
begin
  -- We perform the HTTP POST request to our Edge Function.
  -- The function is deployed with --no-verify-jwt, so it does not require an Authorization header.
  -- The payload is the entire new report row, sent as JSON.
  perform net.http_post(
    url := edge_function_url,
    body := row_to_json(new)::jsonb
  );

  return new;
end;
$$;

-- Step 2: Create the trigger.
-- This trigger fires AFTER a new row is inserted into the 'reports' table.
create trigger on_new_report
after insert on public.reports
for each row execute procedure public.handle_new_report_for_notification();
