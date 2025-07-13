-- Recreate the function to only execute if the new report has a valid location
create or replace function public.handle_new_report()
returns trigger
language plpgsql
security definer set search_path = extensions, public
as $$
begin
  -- Only proceed if the report has a location
  if new.location is not null then
    perform net.http_post(
      url:= 'https://your-project-ref.supabase.co/functions/v1/send-proximity-notification',
      headers:= '{"Content-Type": "application/json", "Authorization": "Bearer YOUR_SUPABASE_SECRET_KEY"}'::jsonb,
      body:= jsonb_build_object(
        'record',
        jsonb_build_object(
          'id', new.id,
          'latitude', ST_Y(new.location::geometry),
          'longitude', ST_X(new.location::geometry)
        )
      )
    );
  end if;
  return new;
end;
$$;
