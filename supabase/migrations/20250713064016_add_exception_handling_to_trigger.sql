-- Recreate the function to add robust exception handling and log the outcome.
create or replace function public.handle_new_report()
returns trigger
language plpgsql
security definer set search_path = extensions, public
as $$
declare
  request_id bigint;
begin
  -- Only proceed if the report has an incident_location
  if new.incident_location is not null then
    begin
      -- Attempt to make the HTTP POST request and capture the request ID
      select net.http_post(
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
      ) into request_id;

      INSERT INTO public.trigger_logs (message) VALUES ('Successfully called http_post. Request ID: ' || request_id);

    exception
      when others then
        -- If any error occurs during the http_post call, log the specific error message
        INSERT INTO public.trigger_logs (message) VALUES ('ERROR in http_post: ' || SQLERRM);
    end;
  end if;
  
  return new;
end;
$$;
