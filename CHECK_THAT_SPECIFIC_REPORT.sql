-- Check the trigger logs for the successful Hoofddorp report
-- Report ID: 3ed1695c-5d0d-4d38-8291-7ac100d28e83

SELECT 
  'TRIGGER LOGS FOR HOOFDDORP REPORT' as info,
  created_at,
  log_message,
  metadata
FROM notification_trigger_logs
WHERE metadata->>'report_id' = '3ed1695c-5d0d-4d38-8291-7ac100d28e83'
ORDER BY created_at;

-- Check the HTTP response
SELECT 
  'HTTP RESPONSE' as info,
  r.id as request_id,
  r.created,
  r.status_code,
  r.content::text as response
FROM net._http_response r
WHERE r.created > NOW() - INTERVAL '2 minutes'
ORDER BY r.created DESC
LIMIT 3;

-- Verify distance to Hoofddorp
WITH report AS (
  SELECT 
    ST_Y(incident_location::geometry) as lat,
    ST_X(incident_location::geometry) as lon
  FROM reports
  WHERE id = '3ed1695c-5d0d-4d38-8291-7ac100d28e83'
)
SELECT 
  'DISTANCE CHECK' as info,
  fp.name,
  ROUND(
    6371 * acos(
      cos(radians(report.lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(report.lon)) + 
      sin(radians(report.lat)) * sin(radians(fp.latitude))
    )::numeric, 
    2
  ) AS distance_km
FROM report
CROSS JOIN favourite_places fp
WHERE fp.name = 'hoofddorp';
