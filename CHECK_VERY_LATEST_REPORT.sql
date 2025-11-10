-- Check for reports created in the last 5 minutes
SELECT 
  id,
  type,
  description,
  ST_Y(incident_location::geometry) as lat,
  ST_X(incident_location::geometry) as lon,
  timestamp,
  NOW() - timestamp as age
FROM reports
WHERE timestamp > NOW() - INTERVAL '5 minutes'
ORDER BY timestamp DESC;

-- If no results, the INSERT might have failed
-- Check for any errors in recent trigger logs
SELECT 
  'RECENT ERRORS' as info,
  created_at,
  log_message,
  metadata
FROM notification_trigger_logs
WHERE created_at > NOW() - INTERVAL '5 minutes'
AND (log_message LIKE '%Error%' OR log_message LIKE '%error%')
ORDER BY created_at DESC;
