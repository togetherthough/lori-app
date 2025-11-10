-- FIXED: Check after submitting test report
-- Run this immediately after submitting a report in the app

-- 1. Check if report was created (without created_at if it doesn't exist)
SELECT 'LATEST REPORT' as info,
  id,
  incident_location,
  'Report created successfully' as status
FROM reports
ORDER BY id DESC  -- Order by ID instead of created_at
LIMIT 1;

-- 2. Check trigger fired
SELECT 'TRIGGER LOGS' as info,
  created_at,
  log_message,
  metadata
FROM notification_trigger_logs
ORDER BY created_at DESC
LIMIT 5;

-- 3. Calculate distance from your latest report to your favourite places
WITH latest_report AS (
  SELECT 
    id,
    incident_location,
    ST_Y(incident_location::geometry) as report_lat,
    ST_X(incident_location::geometry) as report_lon
  FROM reports
  ORDER BY id DESC  -- Use ID instead of created_at
  LIMIT 1
)
SELECT 
  'DISTANCE CHECK' as info,
  fp.name as favourite_place,
  lr.report_lat,
  lr.report_lon,
  fp.latitude as place_lat,
  fp.longitude as place_lon,
  ROUND(
    6371 * acos(
      cos(radians(lr.report_lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(lr.report_lon)) + 
      sin(radians(lr.report_lat)) * sin(radians(fp.latitude))
    )::numeric, 
    2
  ) AS distance_km,
  CASE 
    WHEN 6371 * acos(
      cos(radians(lr.report_lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(lr.report_lon)) + 
      sin(radians(lr.report_lat)) * sin(radians(fp.latitude))
    ) <= 1.0
    THEN '✓ Within 1km - SHOULD trigger notification'
    ELSE '✗ Too far - will NOT trigger notification'
  END as should_notify
FROM favourite_places fp
CROSS JOIN latest_report lr
WHERE fp.latitude IS NOT NULL AND fp.longitude IS NOT NULL
ORDER BY distance_km;

-- 4. Check your FCM token is still valid
SELECT 'FCM TOKEN STATUS' as info,
  CASE 
    WHEN p.fcm_token IS NOT NULL THEN '✓ FCM token exists'
    ELSE '✗ FCM token missing'
  END as status,
  LEFT(p.fcm_token, 50) || '...' as token_preview
FROM profiles p
JOIN auth.users au ON au.id = p.id
WHERE au.email = 'your-email@example.com'
LIMIT 1;
