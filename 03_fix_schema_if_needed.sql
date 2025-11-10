-- SCHEMA FIX SCRIPT
-- Only run this if your checks showed problems
-- Run in: Supabase Dashboard > SQL Editor

-- FIX 1: Rename user_profiles to profiles (if needed)
DO $$
BEGIN
  IF EXISTS (
    SELECT FROM information_schema.tables 
    WHERE table_schema = 'public' AND table_name = 'user_profiles'
  ) AND NOT EXISTS (
    SELECT FROM information_schema.tables 
    WHERE table_schema = 'public' AND table_name = 'profiles'
  ) THEN
    ALTER TABLE public.user_profiles RENAME TO profiles;
    RAISE NOTICE '✓ Renamed user_profiles to profiles';
  ELSE
    RAISE NOTICE 'No rename needed';
  END IF;
END $$;

-- FIX 2: Add latitude/longitude columns (if missing)
ALTER TABLE favourite_places 
ADD COLUMN IF NOT EXISTS latitude double precision,
ADD COLUMN IF NOT EXISTS longitude double precision;

-- FIX 3: Extract coordinates from existing location data
-- Handle geography type by casting to geometry
UPDATE favourite_places
SET 
  latitude = ST_Y(location::geometry),
  longitude = ST_X(location::geometry)
WHERE location IS NOT NULL 
AND (latitude IS NULL OR longitude IS NULL);

-- FIX 4: Create trigger to auto-populate coordinates for future inserts
CREATE OR REPLACE FUNCTION update_favourite_place_coordinates()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.location IS NOT NULL THEN
    -- Cast geography to geometry for coordinate extraction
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

-- Verify fixes
SELECT 'VERIFICATION' as check_type,
  CASE 
    WHEN EXISTS (SELECT FROM information_schema.tables WHERE table_name = 'profiles')
    THEN '✓ profiles table exists'
    ELSE '✗ Still missing profiles table'
  END as result
UNION ALL
SELECT 'VERIFICATION',
  CASE 
    WHEN EXISTS (SELECT FROM information_schema.columns WHERE table_name = 'favourite_places' AND column_name = 'latitude')
    THEN '✓ latitude column exists'
    ELSE '✗ Still missing latitude'
  END;
