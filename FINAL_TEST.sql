-- FINAL TEST - After fixing both issues
-- This should successfully send you a notification!

-- Insert a test report near Hoofddorp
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
    ST_MakePoint(4.66, 52.301),  -- Near Hoofddorp (0.10 km away)
    4326
  )::geography,
  'FINAL TEST - Should work now!',
  'pending',
  NOW(),
  ARRAY['final_test']::text[]
);

-- Wait for processing
SELECT pg_sleep(3);

-- Check trigger logs
SELECT 
  'TRIGGER LOGS' as info,
  created_at,
  log_message,
  metadata->>'sent_location' as location_sent
FROM notification_trigger_logs
ORDER BY created_at DESC
LIMIT 5;

-- Check HTTP response
SELECT 
  'HTTP RESPONSE' as info,
  id,
  status_code,
  CASE 
    WHEN status_code = 200 THEN '✅ SUCCESS!'
    ELSE '❌ FAILED'
  END as result,
  content::text as response
FROM net._http_response
ORDER BY created DESC
LIMIT 1;
