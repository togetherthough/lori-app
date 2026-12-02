-- Enable Row Level Security on the trigger log table.
-- It was created without RLS, which left it readable/writable by anyone holding the public anon key.
-- No policies are added, so anon and authenticated clients get no access.
-- The SECURITY DEFINER trigger function runs as the table owner, which bypasses RLS, so logging keeps working.
alter table if exists public.notification_trigger_logs enable row level security;
