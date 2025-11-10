-- Use the exact same format that worked for the third report
-- Report ID 84b4fa95 successfully stored Hoofddorp coordinates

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
    ST_MakePoint(4.66, 52.301),  -- Exact coordinates that worked before
    4326
  )::geography,
  'TEST 2 - Should be near Hoofddorp',
  'pending',
  NOW(),
  ARRAY['test']::text[]
);

-- Check immediately
SELECT 
  'LATEST REPORT' as info,
  id,
  type,
  ST_Y(incident_location::geometry) as latitude,
  ST_X(incident_location::geometry) as longitude,
  CASE 
    WHEN ST_Y(incident_location::geometry) BETWEEN 52.29 AND 52.31
    AND ST_X(incident_location::geometry) BETWEEN 4.65 AND 4.67
    THEN '✅ CORRECT - Near Hoofddorp!'
    WHEN ST_Y(incident_location::geometry) BETWEEN 51.90 AND 51.92
    AND ST_X(incident_location::geometry) BETWEEN 4.46 AND 4.48
    THEN '❌ WRONG - Shows Erasmus location'
    ELSE '❓ Unknown location'
  END as location_check
FROM reports
ORDER BY timestamp DESC
LIMIT 1;

-- Check distance to Hoofddorp
WITH latest AS (
  SELECT 
    ST_Y(incident_location::geometry) as lat,
    ST_X(incident_location::geometry) as lon
  FROM reports
  ORDER BY timestamp DESC
  LIMIT 1
)
SELECT 
  fp.name,
  ROUND(
    6371 * acos(
      cos(radians(latest.lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(latest.lon)) + 
      sin(radians(latest.lat)) * sin(radians(fp.latitude))
    )::numeric, 
    2
  ) AS distance_km
FROM latest
CROSS JOIN favourite_places fp
WHERE fp.name IN ('hoofddorp', 'erasmus')
ORDER BY distance_km;
