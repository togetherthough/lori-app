-- Very simple insert test with minimal fields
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
  ST_GeogFromText('POINT(4.66 52.301)'),  -- Hoofddorp coordinates
  'SIMPLE TEST ' || NOW()::text,  -- Unique description with timestamp
  'pending',
  NOW(),
  ARRAY['test']::text[]
)
RETURNING 
  id,
  description,
  ST_Y(incident_location::geometry) as latitude,
  ST_X(incident_location::geometry) as longitude;

-- This should immediately show what was inserted
