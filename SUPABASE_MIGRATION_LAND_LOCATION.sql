-- Migration: Add RPC function for updating land location with PostGIS geometry
-- Run this in Supabase SQL Editor

-- Function to update land location with WKT (Well-Known Text) polygon
CREATE OR REPLACE FUNCTION update_land_location(
  land_id UUID,
  location_wkt TEXT
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  UPDATE lands
  SET location = ST_GeomFromText(location_wkt, 4326)
  WHERE id = land_id;
END;
$$;

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION update_land_location(UUID, TEXT) TO authenticated;

-- Optional: Function to insert land with location in one go
CREATE OR REPLACE FUNCTION insert_land_with_location(
  p_name TEXT,
  p_owner_id UUID,
  p_location_wkt TEXT,
  p_lease_start DATE DEFAULT NULL,
  p_lease_end DATE DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  new_land_id UUID;
BEGIN
  INSERT INTO lands (name, owner_id, location, lease_start, lease_end)
  VALUES (
    p_name,
    p_owner_id,
    ST_GeomFromText(p_location_wkt, 4326),
    p_lease_start,
    p_lease_end
  )
  RETURNING id INTO new_land_id;

  RETURN new_land_id;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION insert_land_with_location(TEXT, UUID, TEXT, DATE, DATE) TO authenticated;

-- Verify the functions were created
SELECT routine_name, routine_type
FROM information_schema.routines
WHERE routine_name IN ('update_land_location', 'insert_land_with_location')
AND routine_schema = 'public';
