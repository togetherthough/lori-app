-- Check what coordinates were actually stored in the latest report
SELECT 
  id,
  type,
  description,
  ST_Y(incident_location::geometry) as stored_latitude,
  ST_X(incident_location::geometry) as stored_longitude,
  incident_location::text as raw_location,
  timestamp
FROM reports
ORDER BY timestamp DESC
LIMIT 3;

-- Expected: lat ~52.30, lon ~4.66 (Hoofddorp)
-- If showing: lat ~51.91, lon ~4.47 (Erasmus) - something is overwriting it!
