-- Check why notification wasn't sent even though Edge Function returned 200

-- 1. Verify you have an FCM token
SELECT 
  'YOUR FCM TOKEN' as info,
  CASE 
    WHEN fcm_token IS NOT NULL THEN '✅ Token exists'
    ELSE '❌ NO TOKEN - This is why!'
  END as status,
  LENGTH(fcm_token) as token_length,
  LEFT(fcm_token, 50) || '...' as token_preview
FROM profiles
WHERE id = (SELECT id FROM auth.users WHERE email = 'your-email@example.com');

-- 2. Check the latest report details
SELECT 
  'LATEST REPORT' as info,
  id,
  type,
  ST_Y(incident_location::geometry) as lat,
  ST_X(incident_location::geometry) as lon
FROM reports
ORDER BY timestamp DESC
LIMIT 1;

-- 3. Calculate if it should have notified you
WITH latest AS (
  SELECT 
    ST_Y(incident_location::geometry) as lat,
    ST_X(incident_location::geometry) as lon
  FROM reports
  ORDER BY timestamp DESC
  LIMIT 1
)
SELECT 
  'SHOULD NOTIFY' as info,
  fp.name,
  ROUND(
    6371 * acos(
      cos(radians(latest.lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(latest.lon)) + 
      sin(radians(latest.lat)) * sin(radians(fp.latitude))
    )::numeric, 
    2
  ) AS distance_km,
  CASE 
    WHEN 6371 * acos(
      cos(radians(latest.lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(latest.lon)) + 
      sin(radians(latest.lat)) * sin(radians(fp.latitude))
    ) <= 1.0
    THEN '✅ Within 1km - should notify'
    ELSE '❌ Too far'
  END as should_notify
FROM latest
CROSS JOIN favourite_places fp
WHERE fp.user_id = (SELECT id FROM auth.users WHERE email = 'your-email@example.com')
ORDER BY distance_km;
