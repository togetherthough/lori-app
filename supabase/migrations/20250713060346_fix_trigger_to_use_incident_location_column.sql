-- Recreate the function to use the correct 'incident_location' column
create or replace function public.handle_new_report()
returns trigger
language plpgsql
security definer set search_path = extensions, public
as $$
begin
  -- Only proceed if the report has an incident_location
  if new.incident_location is not null then
    perform net.http_post(
      url:= 'https://your-project-ref.supabase.co/functions/v1/send-proximity-notification',
      headers:= '{"Content-Type": "application/json", "Authorization": "Bearer YOUR_SUPABASE_SECRET_KEY"}'::jsonb,
      body:= jsonb_build_object(
        'record',
        jsonb_build_object(
          'id', new.id,
          'latitude', ST_Y(new.incident_location::geometry),
          'longitude', ST_X(new.incident_location::geometry)
        )
      )
    );
  end if;
  return new;
end;
$$;
