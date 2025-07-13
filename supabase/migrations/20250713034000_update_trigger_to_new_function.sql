-- Recreate the function to point to the new, consolidated edge function
create or replace function public.handle_new_report()
returns trigger
language plpgsql
security definer set search_path = extensions, public
as $$
begin
  perform net.http_post(
    url:= 'https://your-project-ref.supabase.co/functions/v1/send-proximity-notification',
    headers:= '{"Content-Type": "application/json", "Authorization": "Bearer YOUR_SUPABASE_SECRET_KEY"}',
    body:= json_build_object('record', new)
  );
  return new;
end;
$$;
