-- Your third report (ID: 84b4fa95) has CORRECT Hoofddorp coordinates!
-- Let's check if it should have triggered a notification

-- 1. Check the stored report
SELECT 
  'REPORT DETAILS' as info,
  id,
  type,
  description,
  ST_Y(incident_location::geometry) as latitude,
  ST_X(incident_location::geometry) as longitude
FROM reports
WHERE id = '84b4fa95-7c63-4615-917f-5ea6caa4b088';

-- 2. Calculate distance to your favourite places
WITH report_location AS (
  SELECT 
    ST_Y(incident_location::geometry) as lat,
    ST_X(incident_location::geometry) as lon
  FROM reports
  WHERE id = '84b4fa95-7c63-4615-917f-5ea6caa4b088'
)
SELECT 
  'DISTANCE CHECK' as info,
  fp.name,
  fp.latitude as place_lat,
  fp.longitude as place_lon,
  ROUND(
    6371 * acos(
      cos(radians(report_location.lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(report_location.lon)) + 
      sin(radians(report_location.lat)) * sin(radians(fp.latitude))
    )::numeric, 
    2
  ) AS distance_km,
  CASE 
    WHEN 6371 * acos(
      cos(radians(report_location.lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(report_location.lon)) + 
      sin(radians(report_location.lat)) * sin(radians(fp.latitude))
    ) <= 1.0
    THEN '🔔 SHOULD HAVE NOTIFIED YOU!'
    ELSE '🔕 Too far'
  END as notification_status
FROM report_location
CROSS JOIN favourite_places fp
ORDER BY distance_km;

-- 3. Check if trigger logs exist for this report
SELECT 
  'TRIGGER LOGS FOR THIS REPORT' as info,
  created_at,
  log_message,
  metadata
FROM notification_trigger_logs
WHERE metadata->>'report_id' = '84b4fa95-7c63-4615-917f-5ea6caa4b088'
ORDER BY created_at;
