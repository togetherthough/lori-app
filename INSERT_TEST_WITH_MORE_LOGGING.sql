-- Insert a new test report with enhanced trigger logging
-- This will help us see exactly where the trigger is failing

-- First, let's add more detailed logging to the trigger
CREATE OR REPLACE FUNCTION public.handle_new_report_for_notification()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  edge_function_url text := 'https://your-project-ref.supabase.co/functions/v1/send-proximity-notification';
  request_id bigint;
BEGIN
  -- Log 1: Trigger started
  INSERT INTO public.notification_trigger_logs (log_message, metadata)
  VALUES ('Trigger started for new report.', jsonb_build_object('report_id', new.id));

  -- Log 2: About to call http_post
  INSERT INTO public.notification_trigger_logs (log_message, metadata)
  VALUES ('About to call http_post', jsonb_build_object('report_id', new.id, 'url', edge_function_url));

  BEGIN
    -- Perform the HTTP POST request
    SELECT net.http_post(
      url := edge_function_url,
      body := row_to_json(new)::jsonb
    ) INTO request_id;

    -- Log 3: HTTP call succeeded
    INSERT INTO public.notification_trigger_logs (log_message, metadata)
    VALUES ('Successfully called http_post.', jsonb_build_object('request_id', request_id, 'report_id', new.id));

  EXCEPTION
    WHEN OTHERS THEN
      -- Log 4: Error occurred
      INSERT INTO public.notification_trigger_logs (log_message, metadata)
      VALUES ('Error during http_post.', jsonb_build_object('error_message', SQLERRM, 'error_state', SQLSTATE));
  END;

  RETURN new;
END;
$$;

-- Now insert a test report
INSERT INTO reports (
  type,
  incident_location,
  description,
  status,
  timestamp,
  categories
)
VALUES (
  'suspicious_activity',
  ST_SetSRID(
    ST_MakePoint(4.66, 52.301),  -- Near Hoofddorp
    4326
  )::geography,
  'TEST WITH ENHANCED LOGGING',
  'pending',
  NOW(),
  ARRAY['test']::text[]
);

-- Wait a moment, then check logs
SELECT pg_sleep(2);

-- Show the latest logs
SELECT 
  created_at,
  log_message,
  metadata
FROM notification_trigger_logs
ORDER BY created_at DESC
LIMIT 10;
