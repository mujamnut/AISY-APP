-- Migration: Add location_json column to lands table
-- Run this in Supabase SQL Editor

-- Add location_json column to store GeoJSON polygon data
ALTER TABLE lands
ADD COLUMN IF NOT EXISTS location_json TEXT;

-- Add latitude and longitude columns if they don't exist
ALTER TABLE lands
ADD COLUMN IF NOT EXISTS latitude DOUBLE PRECISION,
ADD COLUMN IF NOT EXISTS longitude DOUBLE PRECISION;

-- Create index on location_json for better performance
CREATE INDEX IF NOT EXISTS idx_lands_location_json ON lands(location_json) WHERE location_json IS NOT NULL;

-- Update existing records: extract centroid coordinates from polygon geometry
UPDATE lands
SET
    latitude = COALESCE(latitude, ST_Y(ST_Centroid(location::geometry))),
    longitude = COALESCE(longitude, ST_X(ST_Centroid(location::geometry)))
WHERE location IS NOT NULL AND ST_GeometryType(location::geometry) = 'POLYGON';

-- Convert existing location data to GeoJSON format (handles all geometry types)
UPDATE lands
SET location_json = ST_AsGeoJSON(location)::text
WHERE location IS NOT NULL
  AND location_json IS NULL;

-- Verify the changes
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_name = 'lands'
AND column_name IN ('location_json', 'latitude', 'longitude')
ORDER BY column_name;