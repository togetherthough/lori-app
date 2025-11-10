-- Check all trigger logs to see if the Edge Function is being called
SELECT 
  created_at,
  log_message,
  metadata
FROM notification_trigger_logs
ORDER BY created_at DESC
LIMIT 20;

-- Check for any errors
SELECT 
  'ERRORS IN LOGS' as info,
  COUNT(*) as error_count
FROM notification_trigger_logs
WHERE log_message LIKE '%Error%'
OR log_message LIKE '%error%';

-- Show any errors
SELECT 
  created_at,
  log_message,
  metadata->>'error_message' as error_details
FROM notification_trigger_logs
WHERE log_message LIKE '%Error%'
OR log_message LIKE '%error%'
ORDER BY created_at DESC;
