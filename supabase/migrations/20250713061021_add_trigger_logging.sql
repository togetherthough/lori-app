-- Create a table to store logs from the trigger
CREATE TABLE public.trigger_logs (
  id SERIAL PRIMARY KEY,
  message TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Recreate the function to add logging
create or replace function public.handle_new_report()
returns trigger
language plpgsql
security definer set search_path = extensions, public
as $$
declare
  incident_loc_text text;
begin
  -- Log the initial state
  incident_loc_text := new.incident_location::text;
  INSERT INTO public.trigger_logs (message) VALUES ('Trigger started. incident_location is: ' || incident_loc_text);

  -- Only proceed if the report has an incident_location
  if new.incident_location is not null then
    INSERT INTO public.trigger_logs (message) VALUES ('incident_location is NOT NULL. Calling Edge Function.');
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
  else
    INSERT INTO public.trigger_logs (message) VALUES ('incident_location IS NULL. Skipping Edge Function call.');
  end if;
  
  return new;
end;
$$;
