-- Debug the complete notification flow after inserting test report

-- 1. Check if test report was inserted
SELECT 
  '1. LATEST TEST REPORT' as step,
  id,
  type,
  ST_AsText(incident_location::geometry) as location,
  description,
  timestamp
FROM reports
WHERE description LIKE 'SIMPLE TEST%'
ORDER BY timestamp DESC
LIMIT 1;

-- 2. Check if trigger fired
SELECT 
  '2. TRIGGER LOG' as step,
  id,
  log_message,
  created_at
FROM notification_trigger_logs
ORDER BY created_at DESC
LIMIT 5;

-- 3. Check HTTP responses from Edge Function
SELECT 
  '3. EDGE FUNCTION RESPONSE' as step,
  id,
  status_code,
  SUBSTRING(content::text, 1, 200) as response_preview,
  created
FROM net._http_response
ORDER BY created DESC
LIMIT 3;

-- 4. Verify user has FCM token
SELECT 
  '4. USER FCM TOKEN' as step,
  au.email,
  p.fcm_token IS NOT NULL as has_token,
  LENGTH(p.fcm_token) as token_length,
  SUBSTRING(p.fcm_token, 1, 50) || '...' as token_preview
FROM auth.users au
JOIN profiles p ON p.id = au.id
WHERE au.email = 'your-email@example.com';

-- 5. Check distance calculation
WITH latest_report AS (
  SELECT id, incident_location
  FROM reports
  WHERE description LIKE 'SIMPLE TEST%'
  ORDER BY timestamp DESC
  LIMIT 1
)
SELECT 
  '5. DISTANCE CALCULATION' as step,
  fp.name as place_name,
  ST_Distance(
    lr.incident_location::geography,
    ST_SetSRID(ST_MakePoint(fp.longitude, fp.latitude), 4326)::geography
  ) / 1000 as distance_km,
  CASE 
    WHEN ST_Distance(
      lr.incident_location::geography,
      ST_SetSRID(ST_MakePoint(fp.longitude, fp.latitude), 4326)::geography
    ) / 1000 <= 50 THEN '✅ Within 50km - should notify'
    ELSE '❌ Too far - no notification'
  END as should_notify
FROM latest_report lr
CROSS JOIN favourite_places fp
WHERE fp.user_id = (SELECT id FROM auth.users WHERE email = 'your-email@example.com');
