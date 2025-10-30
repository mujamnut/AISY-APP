-- Fix RPC functions to use location_json (GeoJSON) instead of location (WKT)
-- Run this in Supabase SQL Editor

-- Function to get all lands with polygon GeoJSON data for display
CREATE OR REPLACE FUNCTION get_lands_with_polygon()
RETURNS TABLE (
  id UUID,
  created_at TIMESTAMPTZ,
  name TEXT,
  area_hectares DOUBLE PRECISION,
  location_json TEXT,
  is_rented BOOLEAN,
  tenant TEXT,
  lease_start DATE,
  lease_end DATE,
  rental_price DOUBLE PRECISION,
  owner_id UUID,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  crop_type TEXT,
  status TEXT,
  assigned_staff_name TEXT,
  assigned_staff_avatar_url TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  RETURN QUERY
  SELECT
    l.id,
    l.created_at,
    l.name,
    COALESCE(l.area_hectares, 0.0) as area_hectares,
    l.location_json as location_json,
    l.is_rented,
    l.tenant,
    l.lease_start,
    l.lease_end,
    l.rental_price,
    COALESCE(l.latitude, 0.0) as latitude,
    COALESCE(l.longitude, 0.0) as longitude,
    l.crop_type,
    l.status,
    l.assigned_staff_name,
    l.assigned_staff_avatar_url
  FROM lands l
  WHERE l.location_json IS NOT NULL
  ORDER BY l.created_at DESC;
END;
$$;

-- Function to get a single land by ID with polygon data
CREATE OR REPLACE FUNCTION get_land_by_id_with_polygon(
  p_land_id UUID
)
RETURNS TABLE (
  id UUID,
  created_at TIMESTAMPTZ,
  name TEXT,
  area_hectares DOUBLE PRECISION,
  location_json TEXT,
  is_rented BOOLEAN,
  tenant TEXT,
  lease_start DATE,
  lease_end DATE,
  rental_price DOUBLE PRECISION,
  owner_id UUID,
  latitude DOUBLE PRECISION,
  longitude DOUBLE PRECISION,
  crop_type TEXT,
  status TEXT,
  assigned_staff_name TEXT,
  assigned_staff_avatar_url TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  RETURN QUERY
  SELECT
    l.id,
    l.created_at,
    l.name,
    COALESCE(l.area_hectares, 0.0) as area_hectares,
    l.location_json as location_json,
    l.is_rented,
    l.tenant,
    l.lease_start,
    l.lease_end,
    l.rental_price,
    l.owner_id,
    COALESCE(l.latitude, 0.0) as latitude,
    COALESCE(l.longitude, 0.0) as longitude,
    l.crop_type,
    l.status,
    l.assigned_staff_name,
    l.assigned_staff_avatar_url
  FROM lands l
  WHERE l.id = p_land_id AND l.location_json IS NOT NULL;
END;
$$;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION get_lands_with_polygon() TO authenticated;
GRANT EXECUTE ON FUNCTION get_land_by_id_with_polygon(UUID) TO authenticated;