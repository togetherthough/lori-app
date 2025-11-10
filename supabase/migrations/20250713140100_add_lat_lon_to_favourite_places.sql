-- Add latitude and longitude columns to favourite_places table
-- These are needed by the Edge Function to calculate distances
-- The existing location column (PostGIS POINT) will remain for compatibility

ALTER TABLE public.favourite_places 
ADD COLUMN IF NOT EXISTS latitude double precision,
ADD COLUMN IF NOT EXISTS longitude double precision;

-- Create a function to extract lat/lon from the location column
CREATE OR REPLACE FUNCTION public.update_favourite_place_coordinates()
RETURNS TRIGGER AS $$
BEGIN
  -- Extract latitude and longitude from the geography POINT
  -- Cast geography to geometry for coordinate extraction
  IF NEW.location IS NOT NULL THEN
    NEW.latitude := ST_Y(NEW.location::geometry);
    NEW.longitude := ST_X(NEW.location::geometry);
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create a trigger to automatically populate lat/lon when location is set
DROP TRIGGER IF EXISTS update_coordinates_trigger ON public.favourite_places;
CREATE TRIGGER update_coordinates_trigger
BEFORE INSERT OR UPDATE ON public.favourite_places
FOR EACH ROW
WHEN (NEW.location IS NOT NULL)
EXECUTE FUNCTION public.update_favourite_place_coordinates();

-- Update existing rows with coordinates
UPDATE public.favourite_places
SET latitude = ST_Y(location::geometry),
    longitude = ST_X(location::geometry)
WHERE location IS NOT NULL;
