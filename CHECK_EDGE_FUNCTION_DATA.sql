-- Check what data is being sent to the Edge Function
-- The latest test report should have triggered it

-- 1. Get the latest test report details (what was sent to Edge Function)
SELECT 
  'DATA SENT TO EDGE FUNCTION' as info,
  id,
  type,
  description,
  status,
  timestamp,
  categories,
  ST_Y(incident_location::geometry) as incident_lat,
  ST_X(incident_location::geometry) as incident_lon,
  incident_location::text as raw_location
FROM reports
WHERE id = '20f94a53-cd83-477d-8a47-282de1ccda3e';

-- 2. Check if YOU have a valid FCM token
SELECT 
  'YOUR FCM TOKEN STATUS' as info,
  p.id as user_id,
  au.email,
  CASE 
    WHEN p.fcm_token IS NOT NULL THEN '✅ FCM token exists'
    ELSE '❌ NO FCM TOKEN - Cannot send notification!'
  END as token_status,
  LENGTH(p.fcm_token) as token_length,
  LEFT(p.fcm_token, 50) || '...' as token_preview
FROM profiles p
JOIN auth.users au ON au.id = p.id
WHERE au.email = 'your-email@example.com';

-- 3. Check your favourite places have coordinates
SELECT 
  'YOUR FAVOURITE PLACES' as info,
  id,
  user_id,
  name,
  latitude,
  longitude,
  CASE 
    WHEN latitude IS NOT NULL AND longitude IS NOT NULL 
    THEN '✅ Has coordinates'
    ELSE '❌ Missing coordinates'
  END as coordinate_status
FROM favourite_places fp
WHERE fp.user_id = (
  SELECT id FROM auth.users WHERE email = 'your-email@example.com'
);

-- 4. Calculate distances (what the Edge Function should calculate)
WITH report_data AS (
  SELECT 
    ST_Y(incident_location::geometry) as report_lat,
    ST_X(incident_location::geometry) as report_lon
  FROM reports
  WHERE id = '20f94a53-cd83-477d-8a47-282de1ccda3e'
)
SELECT 
  'DISTANCE CALCULATION' as info,
  fp.name as favourite_place,
  fp.latitude as place_lat,
  fp.longitude as place_lon,
  report_data.report_lat as incident_lat,
  report_data.report_lon as incident_lon,
  ROUND(
    6371 * acos(
      cos(radians(report_data.report_lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(report_data.report_lon)) + 
      sin(radians(report_data.report_lat)) * sin(radians(fp.latitude))
    )::numeric, 
    2
  ) AS distance_km,
  CASE 
    WHEN 6371 * acos(
      cos(radians(report_data.report_lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(report_data.report_lon)) + 
      sin(radians(report_data.report_lat)) * sin(radians(fp.latitude))
    ) <= 1.0
    THEN '🔔 SHOULD NOTIFY YOU!'
    ELSE '🔕 Too far - no notification'
  END as should_notify
FROM report_data
CROSS JOIN favourite_places fp
WHERE fp.user_id = (
  SELECT id FROM auth.users WHERE email = 'your-email@example.com'
)
ORDER BY distance_km;
