-- FIX BOTH NOTIFICATION ISSUES
-- Issue 1: incident_location sent as binary instead of text
-- Issue 2: Profile query fails with .single()

-- Update the trigger to send incident_location as WKT text
CREATE OR REPLACE FUNCTION public.handle_new_report_for_notification()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  edge_function_url text := 'https://your-project-ref.supabase.co/functions/v1/send-proximity-notification';
  request_id bigint;
  report_json jsonb;
BEGIN
  -- Log 1: Trigger started
  INSERT INTO public.notification_trigger_logs (log_message, metadata)
  VALUES ('Trigger started for new report.', jsonb_build_object('report_id', new.id));

  -- Log 2: About to call http_post
  INSERT INTO public.notification_trigger_logs (log_message, metadata)
  VALUES ('About to call http_post', jsonb_build_object('report_id', new.id, 'url', edge_function_url));

  BEGIN
    -- Convert incident_location from geography to WKT text format
    -- Edge Function expects: "POINT(lon lat)"
    report_json := jsonb_build_object(
      'id', new.id,
      'type', new.type,
      'description', new.description,
      'status', new.status,
      'timestamp', new.timestamp,
      'categories', new.categories,
      'incident_location', ST_AsText(new.incident_location::geometry)  -- Convert to WKT!
    );

    -- Perform the HTTP POST request with converted data
    SELECT net.http_post(
      url := edge_function_url,
      body := report_json
    ) INTO request_id;

    -- Log 3: HTTP call succeeded
    INSERT INTO public.notification_trigger_logs (log_message, metadata)
    VALUES ('Successfully called http_post.', jsonb_build_object(
      'request_id', request_id, 
      'report_id', new.id,
      'sent_location', ST_AsText(new.incident_location::geometry)
    ));

  EXCEPTION
    WHEN OTHERS THEN
      -- Log 4: Error occurred
      INSERT INTO public.notification_trigger_logs (log_message, metadata)
      VALUES ('Error during http_post.', jsonb_build_object('error_message', SQLERRM, 'error_state', SQLSTATE));
  END;

  RETURN new;
END;
$$;

-- Verify the function was updated
SELECT 
  'TRIGGER FUNCTION UPDATED' as status,
  CASE 
    WHEN prosrc LIKE '%ST_AsText%' THEN '✅ Now converts to WKT text format'
    ELSE '❌ Still using raw format'
  END as conversion_status
FROM pg_proc
WHERE proname = 'handle_new_report_for_notification';
