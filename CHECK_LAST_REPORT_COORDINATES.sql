-- Check what coordinates were actually stored in the last report
SELECT 
  id,
  type,
  description,
  ST_Y(incident_location::geometry) as stored_latitude,
  ST_X(incident_location::geometry) as stored_longitude,
  incident_location::text as raw_location
FROM reports
ORDER BY timestamp DESC
LIMIT 3;

-- Expected for Hoofddorp test: lat ~52.30, lon ~4.66
-- If showing lat ~37.78, lon ~-122.42, that's San Francisco (wrong!)
