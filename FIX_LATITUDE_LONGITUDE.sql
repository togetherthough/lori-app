-- FIXED: Add latitude/longitude columns and extract from geography type
-- Run this in Supabase Dashboard > SQL Editor

-- Step 1: Add columns if they don't exist
ALTER TABLE favourite_places 
ADD COLUMN IF NOT EXISTS latitude double precision,
ADD COLUMN IF NOT EXISTS longitude double precision;

-- Step 2: Extract coordinates from geography column
-- Geography type needs to be cast to geometry first
UPDATE favourite_places
SET 
  latitude = ST_Y(location::geometry),
  longitude = ST_X(location::geometry)
WHERE location IS NOT NULL;

-- Step 3: Create trigger for future inserts
CREATE OR REPLACE FUNCTION update_favourite_place_coordinates()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.location IS NOT NULL THEN
    -- Cast geography to geometry before extracting coordinates
    NEW.latitude := ST_Y(NEW.location::geometry);
    NEW.longitude := ST_X(NEW.location::geometry);
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS update_coordinates_trigger ON favourite_places;
CREATE TRIGGER update_coordinates_trigger
BEFORE INSERT OR UPDATE ON favourite_places
FOR EACH ROW
WHEN (NEW.location IS NOT NULL)
EXECUTE FUNCTION update_favourite_place_coordinates();

-- Step 4: Verify the fix worked
SELECT 
  id,
  name,
  latitude,
  longitude,
  CASE 
    WHEN latitude IS NOT NULL AND longitude IS NOT NULL 
    THEN '✓ Coordinates populated successfully'
    ELSE '✗ Still missing coordinates'
  END as status
FROM favourite_places;
