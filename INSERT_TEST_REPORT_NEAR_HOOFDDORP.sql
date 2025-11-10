-- Insert a test report near Hoofddorp (within 1km)
-- This simulates someone reporting an incident near your favourite place

-- Hoofddorp coordinates: 52.3002, 4.6593
-- Let's place the incident 0.5km away (within the 1km threshold)

INSERT INTO reports (
  type,
  incident_location,
  description,
  status,
  timestamp,
  categories
)
VALUES (
  'suspicious_activity',  -- Required: type of report
  ST_SetSRID(
    ST_MakePoint(4.6600, 52.3010),  -- Slightly offset from Hoofddorp center
    4326
  )::geography,
  'Test notification - incident near Hoofddorp',  -- Description
  'pending',  -- Status
  NOW(),  -- Current timestamp
  ARRAY['test', 'notification']::text[]  -- Categories array
);

-- Check if the report was created
SELECT 
  'TEST REPORT CREATED' as status,
  id,
  ST_Y(incident_location::geometry) as lat,
  ST_X(incident_location::geometry) as lon
FROM reports
ORDER BY id DESC
LIMIT 1;

-- Check if trigger fired
SELECT 
  'TRIGGER LOG' as status,
  created_at,
  log_message,
  metadata
FROM notification_trigger_logs
ORDER BY created_at DESC
LIMIT 3;

-- Calculate distance to verify it's within 1km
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
  fp.name as favourite_place,
  ROUND(
    6371 * acos(
      cos(radians(lr.report_lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(lr.report_lon)) + 
      sin(radians(lr.report_lat)) * sin(radians(fp.latitude))
    )::numeric, 
    3
  ) AS distance_km,
  CASE 
    WHEN 6371 * acos(
      cos(radians(lr.report_lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(lr.report_lon)) + 
      sin(radians(lr.report_lat)) * sin(radians(fp.latitude))
    ) <= 1.0
    THEN '✓ SHOULD trigger notification!'
    ELSE '✗ Too far'
  END as should_notify
FROM favourite_places fp
CROSS JOIN latest_report lr
WHERE fp.name = 'hoofddorp'
ORDER BY distance_km;
