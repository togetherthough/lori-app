-- FIX CRITICAL BUG: Trigger is calling wrong Edge Function URL
-- Current (wrong): https://your-project-ref.supabase.co/...
-- Correct: https://your-project-ref.supabase.co/...

CREATE OR REPLACE FUNCTION public.handle_new_report_for_notification()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  edge_function_url text := 'https://your-project-ref.supabase.co/functions/v1/send-proximity-notification';  -- FIXED URL!
  request_id bigint;
BEGIN
  -- Log that the trigger has started.
  INSERT INTO public.notification_trigger_logs (log_message, metadata)
  VALUES ('Trigger started for new report.', jsonb_build_object('report_id', new.id));

  -- Use an exception block to catch any errors during the HTTP request.
  BEGIN
    -- Perform the HTTP POST request and get the request ID.
    SELECT net.http_post(
      url := edge_function_url,
      body := row_to_json(new)::jsonb
    ) INTO request_id;

    -- Log the success of the HTTP call.
    INSERT INTO public.notification_trigger_logs (log_message, metadata)
    VALUES ('Successfully called http_post.', jsonb_build_object('request_id', request_id));

  EXCEPTION
    WHEN others THEN
      -- If any error occurs, log the error message.
      INSERT INTO public.notification_trigger_logs (log_message, metadata)
      VALUES ('Error during http_post.', jsonb_build_object('error_message', SQLERRM));
  END;

  RETURN new;
END;
$$;

-- Verify the fix
SELECT 
  proname as function_name,
  CASE 
    WHEN prosrc LIKE '%your-project-ref%' THEN '✅ CORRECT URL'
    WHEN prosrc LIKE '%your-project-ref%' THEN '❌ WRONG URL (has lapr prefix)'
    ELSE '❓ Unknown'
  END as url_status
FROM pg_proc
WHERE proname = 'handle_new_report_for_notification';
