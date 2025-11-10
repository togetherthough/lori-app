-- Simpler test - insert with explicit WKT format
-- Hoofddorp: latitude 52.3002, longitude 4.6593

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
  ST_GeogFromText('POINT(4.6600 52.3010)'),  -- Using explicit WKT: POINT(lon lat)
  'SIMPLE TEST - Hoofddorp vicinity',
  'pending',
  NOW(),
  ARRAY['test']::text[]
);

-- Immediately check what was stored
SELECT 
  'JUST INSERTED' as info,
  id,
  type,
  ST_Y(incident_location::geometry) as latitude,
  ST_X(incident_location::geometry) as longitude,
  CASE 
    WHEN ST_Y(incident_location::geometry) BETWEEN 52.0 AND 53.0 
    AND ST_X(incident_location::geometry) BETWEEN 4.0 AND 5.0
    THEN '✓ Correct - Netherlands coordinates'
    ELSE '✗ Wrong coordinates'
  END as coordinate_check
FROM reports
ORDER BY timestamp DESC
LIMIT 1;

-- Calculate distance to Hoofddorp
WITH latest_report AS (
  SELECT 
    ST_Y(incident_location::geometry) as lat,
    ST_X(incident_location::geometry) as lon
  FROM reports
  ORDER BY timestamp DESC
  LIMIT 1
)
SELECT 
  'DISTANCE TO HOOFDDORP' as info,
  lr.lat as report_lat,
  lr.lon as report_lon,
  fp.latitude as hoofddorp_lat,
  fp.longitude as hoofddorp_lon,
  ROUND(
    6371 * acos(
      cos(radians(lr.lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(lr.lon)) + 
      sin(radians(lr.lat)) * sin(radians(fp.latitude))
    )::numeric, 
    2
  ) AS distance_km,
  CASE 
    WHEN 6371 * acos(
      cos(radians(lr.lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(lr.lon)) + 
      sin(radians(lr.lat)) * sin(radians(fp.latitude))
    ) <= 1.0
    THEN '✓ Should notify!'
    ELSE '✗ Too far'
  END as should_notify
FROM latest_report lr
CROSS JOIN favourite_places fp
WHERE fp.name = 'hoofddorp';
