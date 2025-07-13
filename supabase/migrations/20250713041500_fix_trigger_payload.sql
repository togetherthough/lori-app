-- Recreate the function to send a clean, specific payload to the edge function
create or replace function public.handle_new_report()
returns trigger
language plpgsql
security definer set search_path = extensions, public
as $$
begin
  perform net.http_post(
    url:= 'https://your-project-ref.supabase.co/functions/v1/send-proximity-notification',
    headers:= '{"Content-Type": "application/json", "Authorization": "Bearer YOUR_SUPABASE_SECRET_KEY"}'::jsonb,
    body:= jsonb_build_object(
      'record',
      jsonb_build_object(
        'id', new.id,
        'latitude', new.latitude,
        'longitude', new.longitude
      )
    )
  );
  return new;
end;
$$;
