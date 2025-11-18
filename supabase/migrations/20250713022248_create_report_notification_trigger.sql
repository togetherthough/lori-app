create or replace function public.handle_new_report() 
returns trigger 
language plpgsql 
security definer set search_path = public
as $$
begin
  perform net.http_post(
    url:= 'https://your-project-ref.supabase.co/functions/v1/report-notifications',
    headers:= '{"Content-Type": "application/json", "Authorization": "Bearer YOUR_SUPABASE_SECRET_KEY"}',
    body:= json_build_object('record', new)
  );
  return new;
end;
$$;

create trigger on_new_report_created
after insert on public.reports
for each row execute procedure public.handle_new_report();
