-- Fix insert_land_with_location function - create single correct version
-- Run this in Supabase SQL Editor

-- Drop all existing versions first
DROP FUNCTION IF EXISTS insert_land_with_location;

-- Create single correct version
CREATE FUNCTION insert_land_with_location(
  p_name TEXT,
  p_owner_id UUID,
  p_location_wkt TEXT,
  p_lease_start DATE,
  p_lease_end DATE,
  p_area_hectares DOUBLE PRECISION,
  p_latitude DOUBLE PRECISION DEFAULT NULL,
  p_longitude DOUBLE PRECISION DEFAULT NULL,
  p_location_json TEXT DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  new_land_id UUID;
BEGIN
  INSERT INTO lands (
    name,
    owner_id,
    location,
    lease_start,
    lease_end,
    area_hectares,
    latitude,
    longitude,
    location_json
  )
  VALUES (
    p_name,
    p_owner_id,
    ST_GeomFromText(p_location_wkt, 4326),
    p_lease_start,
    p_lease_end,
    p_area_hectares,
    p_latitude,
    p_longitude,
    p_location_json
  )
  RETURNING id INTO new_land_id;

  RETURN new_land_id;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION insert_land_with_location(
  TEXT, UUID, TEXT, DATE, DATE, DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, TEXT
) TO authenticated;

-- Verify the function was created
SELECT routine_name, routine_type
FROM information_schema.routines
WHERE routine_name = 'insert_land_with_location'
AND routine_schema = 'public';