-- After inserting the test report, run this to see if notification was sent

-- 1. Check latest report location
SELECT 
  'LATEST REPORT' as info,
  id,
  ST_Y(incident_location::geometry) as incident_lat,
  ST_X(incident_location::geometry) as incident_lon,
  'This is where the incident happened' as description
FROM reports
ORDER BY id DESC
LIMIT 1;

-- 2. Check database trigger fired
SELECT 
  'TRIGGER LOGS' as info,
  created_at,
  log_message,
  metadata
FROM notification_trigger_logs
ORDER BY created_at DESC
LIMIT 5;

-- 3. Your favourite places
SELECT 
  'YOUR FAVOURITE PLACES' as info,
  name,
  latitude,
  longitude
FROM favourite_places
ORDER BY name;

-- 4. Distance calculation - which places should be notified?
WITH latest_report AS (
  SELECT 
    id,
    ST_Y(incident_location::geometry) as report_lat,
    ST_X(incident_location::geometry) as report_lon
  FROM reports
  ORDER BY id DESC
  LIMIT 1
)
SELECT 
  'DISTANCE TO PLACES' as info,
  fp.name as your_favourite_place,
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
    THEN '🔔 YOU SHOULD GET NOTIFIED!'
    ELSE '🔕 Too far - no notification'
  END as notification_status
FROM favourite_places fp
CROSS JOIN latest_report lr
ORDER BY distance_km;
