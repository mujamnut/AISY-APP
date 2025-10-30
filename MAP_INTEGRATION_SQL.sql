-- Map Integration Database Schema for Agricultural Field Management
-- These tables support advanced map visualization and geospatial analytics

-- Extended field table with geospatial data
ALTER TABLE lands ADD COLUMN IF NOT EXISTS boundary_coordinates JSONB;
ALTER TABLE lands ADD COLUMN IF NOT EXISTS center_latitude DECIMAL(10,8);
ALTER TABLE lands ADD COLUMN IF NOT EXISTS center_longitude DECIMAL(11,8);
ALTER TABLE lands ADD COLUMN IF NOT EXISTS area_square_meters DECIMAL(12,2);
ALTER TABLE lands ADD COLUMN IF NOT EXISTS perimeter_meters DECIMAL(10,2);
ALTER TABLE lands ADD COLUMN IF NOT EXISTS elevation_meters DECIMAL(8,2);
ALTER TABLE lands ADD COLUMN IF NOT EXISTS soil_type VARCHAR(100);
ALTER TABLE lands ADD COLUMN IF NOT EXISTS drainage_type VARCHAR(50);
ALTER TABLE lands ADD COLUMN IF NOT EXISTS topography VARCHAR(50);

-- Task location tracking table
CREATE TABLE IF NOT EXISTS task_locations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    task_id UUID NOT NULL REFERENCES enhanced_field_tasks(id) ON DELETE CASCADE,
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    latitude DECIMAL(10,8) NOT NULL,
    longitude DECIMAL(11,8) NOT NULL,
    elevation DECIMAL(8,2),
    accuracy_meters DECIMAL(6,2),
    location_type VARCHAR(50) DEFAULT 'work_area', -- 'work_area', 'access_point', 'storage', 'equipment'
    notes TEXT,
    metadata JSONB,
    recorded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    recorded_by UUID REFERENCES users(id),

    CONSTRAINT valid_latitude CHECK (latitude >= -90 AND latitude <= 90),
    CONSTRAINT valid_longitude CHECK (longitude >= -180 AND longitude <= 180),
    CONSTRAINT valid_accuracy CHECK (accuracy_meters >= 0)
);

-- Geospatial zones for field management
CREATE TABLE IF NOT EXISTS field_zones (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    zone_name VARCHAR(100) NOT NULL,
    zone_type VARCHAR(50) NOT NULL, -- 'planting', 'irrigation', 'fertilizer', 'harvest', 'access'
    boundary_coordinates JSONB NOT NULL,
    area_square_meters DECIMAL(12,2),
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_zone_type CHECK (zone_type IN ('planting', 'irrigation', 'fertilizer', 'harvest', 'access', 'buffer', 'restricted'))
);

-- Weather stations for field monitoring
CREATE TABLE IF NOT EXISTS weather_stations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL,
    latitude DECIMAL(10,8) NOT NULL,
    longitude DECIMAL(11,8) NOT NULL,
    elevation DECIMAL(8,2),
    station_type VARCHAR(50) DEFAULT 'field', -- 'field', 'regional', 'satellite'
    is_active BOOLEAN DEFAULT true,
    data_provider VARCHAR(100),
    station_metadata JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Irrigation systems mapping
CREATE TABLE IF NOT EXISTS irrigation_systems (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    system_type VARCHAR(50) NOT NULL, -- 'drip', 'sprinkler', 'flood', 'center_pivot'
    system_coordinates JSONB NOT NULL, -- Linear features for pipes/channels
    coverage_area JSONB, -- Area served by this system
    flow_rate_liters_per_minute DECIMAL(8,2),
    pressure_kpa DECIMAL(6,2),
    water_source VARCHAR(100),
    installation_date DATE,
    last_maintenance DATE,
    is_operational BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_system_type CHECK (system_type IN ('drip', 'sprinkler', 'flood', 'center_pivot', 'furrow', 'sub_irrigation')),
    CONSTRAINT valid_flow_rate CHECK (flow_rate_liters_per_minute > 0),
    CONSTRAINT valid_pressure CHECK (pressure_kpa >= 0)
);

-- Soil sampling locations and data
CREATE TABLE IF NOT EXISTS soil_samples (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    sample_point_lat DECIMAL(10,8) NOT NULL,
    sample_point_lng DECIMAL(11,8) NOT NULL,
    sample_depth_cm DECIMAL(5,2) DEFAULT 0.00,
    ph_level DECIMAL(4,2),
    nitrogen_content DECIMAL(6,2),
    phosphorus_content DECIMAL(6,2),
    potassium_content DECIMAL(6,2),
    organic_matter DECIMAL(5,2),
    soil_texture VARCHAR(50), -- 'sand', 'silt', 'clay', 'loam', etc.
    salinity DECIMAL(6,2),
    moisture_content DECIMAL(5,2),
    sample_date DATE,
    lab_results JSONB,
    recommendations TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_ph CHECK (ph_level >= 0 AND ph_level <= 14),
    CONSTRAINT valid_depth CHECK (sample_depth_cm >= 0),
    CONSTRAINT valid_nutrients CHECK (nitrogen_content >= 0 AND phosphorus_content >= 0 AND potassium_content >= 0)
);

-- Pest and disease observation points
CREATE TABLE IF NOT EXISTS pest_observations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    observation_lat DECIMAL(10,8) NOT NULL,
    observation_lng DECIMAL(11,8) NOT NULL,
    pest_type VARCHAR(100) NOT NULL,
    disease_type VARCHAR(100),
    severity_level INTEGER DEFAULT 1, -- 1-5 scale
    affected_area_square_meters DECIMAL(10,2),
    symptoms TEXT,
    treatment_applied TEXT,
    observation_date DATE,
    weather_conditions JSONB,
    images JSONB, -- Array of image URLs
    reported_by UUID REFERENCES users(id),
    verified_by UUID REFERENCES users(id),
    verified_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_severity CHECK (severity_level >= 1 AND severity_level <= 5),
    CONSTRAINT valid_affected_area CHECK (affected_area_square_meters >= 0)
);

-- Equipment tracking and locations
CREATE TABLE IF NOT EXISTS equipment_tracking (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    equipment_id UUID NOT NULL,
    land_id UUID REFERENCES lands(id) ON DELETE CASCADE,
    current_lat DECIMAL(10,8),
    current_lng DECIMAL(11,8),
    last_update TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    status VARCHAR(50) DEFAULT 'idle', -- 'idle', 'working', 'moving', 'maintenance'
    operator_id UUID REFERENCES users(id),
    fuel_level DECIMAL(5,2), -- Percentage
    operating_hours DECIMAL(8,2),
    maintenance_hours DECIMAL(8,2),
    location_history JSONB, -- Array of previous locations
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_fuel CHECK (fuel_level >= 0 AND fuel_level <= 100),
    CONSTRAINT valid_hours CHECK (operating_hours >= 0 AND maintenance_hours >= 0)
);

-- Yield mapping by field zones
CREATE TABLE IF NOT EXISTS yield_maps (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    harvest_date DATE NOT NULL,
    zone_id UUID REFERENCES field_zones(id) ON DELETE SET NULL,
    yield_zone_coordinates JSONB NOT NULL, -- Polygon for this yield zone
    yield_kg_per_hectare DECIMAL(8,2) NOT NULL,
    moisture_content DECIMAL(5,2),
    quality_grade VARCHAR(20),
    crop_variety VARCHAR(100),
    harvesting_method VARCHAR(50),
    weather_during_harvest JSONB,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_yield CHECK (yield_kg_per_hectare > 0),
    CONSTRAINT valid_moisture CHECK (moisture_content >= 0 AND moisture_content <= 100)
);

-- GPS route tracking for field operations
CREATE TABLE IF NOT EXISTS field_routes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    route_name VARCHAR(100) NOT NULL,
    operation_type VARCHAR(50) NOT NULL, -- 'planting', 'spraying', 'harvesting', 'fertilizing'
    route_coordinates JSONB NOT NULL, -- Array of GPS points
    start_time TIMESTAMP WITH TIME ZONE NOT NULL,
    end_time TIMESTAMP WITH TIME ZONE,
    distance_meters DECIMAL(10,2),
    average_speed_kmh DECIMAL(6,2),
    equipment_used UUID REFERENCES equipment_tracking(equipment_id),
    operator_id UUID REFERENCES users(id),
    route_metadata JSONB, -- Includes width, overlap, etc.
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_distance CHECK (distance_meters >= 0),
    CONSTRAINT valid_speed CHECK (average_speed_kmh >= 0)
);

-- Field boundary change history
CREATE TABLE IF NOT EXISTS boundary_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    old_boundary JSONB,
    new_boundary JSONB NOT NULL,
    change_type VARCHAR(50) NOT NULL, -- 'expansion', 'reduction', 'subdivision', 'merge'
    change_reason TEXT,
    area_change_square_meters DECIMAL(12,2),
    changed_by UUID REFERENCES users(id),
    approved_by UUID REFERENCES users(id),
    change_date DATE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_change_type CHECK (change_type IN ('expansion', 'reduction', 'subdivision', 'merge', 'correction'))
);

-- Satellite imagery metadata
CREATE TABLE IF NOT EXISTS satellite_imagery (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID REFERENCES lands(id) ON DELETE CASCADE,
    image_date DATE NOT NULL,
    image_provider VARCHAR(100),
    satellite_name VARCHAR(100),
    image_type VARCHAR(50), -- 'optical', 'radar', 'multispectral', 'thermal'
    resolution_meters DECIMAL(6,2),
    cloud_coverage_percentage DECIMAL(5,2),
    image_url TEXT,
    thumbnail_url TEXT,
    ndvi_data JSONB, -- Normalized Difference Vegetation Index data
    spectral_bands JSONB,
    processing_level VARCHAR(20),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_resolution CHECK (resolution_meters > 0),
    CONSTRAINT valid_cloud_coverage CHECK (cloud_coverage_percentage >= 0 AND cloud_coverage_percentage <= 100)
);

-- Map layer configurations for different views
CREATE TABLE IF NOT EXISTS map_layer_configs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    layer_name VARCHAR(100) NOT NULL UNIQUE,
    layer_type VARCHAR(50) NOT NULL, -- 'field_boundary', 'task_location', 'weather', 'soil', 'yield'
    data_source VARCHAR(100), -- Table or API source
    style_configuration JSONB NOT NULL, -- Colors, symbols, etc.
    is_visible BOOLEAN DEFAULT true,
    z_index INTEGER DEFAULT 0,
    min_zoom_level INTEGER DEFAULT 1,
    max_zoom_level INTEGER DEFAULT 20,
    refresh_interval_minutes INTEGER DEFAULT 60,
    filter_conditions JSONB,
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_zoom_levels CHECK (min_zoom_level >= 1 AND max_zoom_level <= 20 AND min_zoom_level <= max_zoom_level),
    CONSTRAINT valid_z_index CHECK (z_index >= 0)
);

-- User map preferences and saved views
CREATE TABLE IF NOT EXISTS user_map_preferences (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    preference_name VARCHAR(100) NOT NULL,
    view_center_lat DECIMAL(10,8),
    view_center_lng DECIMAL(11,8),
    zoom_level INTEGER DEFAULT 15,
    visible_layers JSONB, -- Array of visible layer IDs
    layer_opacity JSONB, -- Object with layer_id: opacity mapping
    saved_filters JSONB,
    is_default BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    UNIQUE(user_id, preference_name),
    CONSTRAINT valid_zoom CHECK (zoom_level >= 1 AND zoom_level <= 20)
);

-- Indexes for geospatial queries
CREATE INDEX IF NOT EXISTS idx_task_locations_coords ON task_locations USING GIST (
    ST_Point(longitude, latitude)
);

CREATE INDEX IF NOT EXISTS idx_task_locations_land ON task_locations(land_id);
CREATE INDEX IF NOT EXISTS idx_task_locations_task ON task_locations(task_id);
CREATE INDEX IF NOT EXISTS idx_task_locations_recorded ON task_locations(recorded_at DESC);

CREATE INDEX IF NOT EXISTS idx_field_zones_land ON field_zones(land_id);
CREATE INDEX IF NOT EXISTS idx_field_zones_type ON field_zones(zone_type);
CREATE INDEX IF NOT EXISTS idx_field_zones_active ON field_zones(is_active) WHERE is_active = true;

CREATE INDEX IF NOT EXISTS idx_weather_stations_coords ON weather_stations USING GIST (
    ST_Point(longitude, latitude)
);
CREATE INDEX IF NOT EXISTS idx_weather_stations_active ON weather_stations(is_active) WHERE is_active = true;

CREATE INDEX IF NOT EXISTS idx_soil_samples_land ON soil_samples(land_id);
CREATE INDEX IF NOT EXISTS idx_soil_samples_coords ON soil_samples USING GIST (
    ST_Point(sample_point_lng, sample_point_lat)
);
CREATE INDEX IF NOT EXISTS idx_soil_samples_date ON soil_samples(sample_date DESC);

CREATE INDEX IF NOT EXISTS idx_pest_observations_land ON pest_observations(land_id);
CREATE INDEX IF NOT EXISTS idx_pest_observations_coords ON pest_observations USING GIST (
    ST_Point(observation_lng, observation_lat)
);
CREATE INDEX IF NOT EXISTS idx_pest_observations_date ON pest_observations(observation_date DESC);

CREATE INDEX IF NOT EXISTS idx_equipment_tracking_coords ON equipment_tracking USING GIST (
    ST_Point(current_lng, current_lat)
);
CREATE INDEX IF NOT EXISTS idx_equipment_tracking_status ON equipment_tracking(status);
CREATE INDEX IF NOT EXISTS idx_equipment_tracking_update ON equipment_tracking(last_update DESC);

CREATE INDEX IF NOT EXISTS idx_yield_maps_land ON yield_maps(land_id);
CREATE INDEX IF NOT EXISTS idx_yield_maps_date ON yield_maps(harvest_date DESC);

CREATE INDEX IF NOT EXISTS idx_field_routes_land ON field_routes(land_id);
CREATE INDEX IF NOT EXISTS idx_field_routes_coords ON field_routes USING GIST (
    ST_GeomFromGeoJSON(route_coordinates::text)
);
CREATE INDEX IF NOT EXISTS idx_field_routes_operation ON field_routes(operation_type);
CREATE INDEX IF NOT EXISTS idx_field_routes_date ON field_routes(start_time DESC);

CREATE INDEX IF NOT EXISTS idx_boundary_history_land ON boundary_history(land_id);
CREATE INDEX IF NOT EXISTS idx_boundary_history_date ON boundary_history(change_date DESC);

CREATE INDEX IF NOT EXISTS idx_satellite_imagery_land ON satellite_imagery(land_id);
CREATE INDEX IF NOT EXISTS idx_satellite_imagery_date ON satellite_imagery(image_date DESC);

CREATE INDEX IF NOT EXISTS idx_map_layer_configs_type ON map_layer_configs(layer_type);
CREATE INDEX IF NOT EXISTS idx_map_layer_configs_visible ON map_layer_configs(is_visible) WHERE is_visible = true;

CREATE INDEX IF NOT EXISTS idx_user_map_preferences_user ON user_map_preferences(user_id);
CREATE INDEX IF NOT EXISTS idx_user_map_preferences_default ON user_map_preferences(user_id, is_default) WHERE is_default = true;

-- Triggers for maintaining data integrity
CREATE OR REPLACE FUNCTION update_boundary_history()
RETURNS TRIGGER AS $$
BEGIN
    -- Log boundary changes when polygon is updated
    IF TG_OP = 'UPDATE' AND OLD.polygon IS DISTINCT FROM NEW.polygon THEN
        INSERT INTO boundary_history (
            land_id,
            old_boundary,
            new_boundary,
            change_type,
            area_change_square_meters,
            changed_by,
            change_date
        ) VALUES (
            NEW.id,
            jsonb_build_object('polygon', OLD.polygon),
            jsonb_build_object('polygon', NEW.polygon),
            'correction',
            COALESCE(NEW.area_hectares, 0) * 10000 - COALESCE(OLD.area_hectares, 0) * 10000,
            NEW.user_id,
            CURRENT_DATE
        );
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_boundary_history
    BEFORE UPDATE ON lands
    FOR EACH ROW
    EXECUTE FUNCTION update_boundary_history();

-- Function to calculate field area from polygon
CREATE OR REPLACE FUNCTION calculate_field_area(field_polygon JSONB)
RETURNS DECIMAL AS $$
DECLARE
    area_sq_meters DECIMAL;
BEGIN
    -- This would use PostGIS functions in a real implementation
    -- For now, return a mock calculation
    SELECT (jsonb_array_length(field_polygon) * 1000)::DECIMAL INTO area_sq_meters;

    RETURN area_sq_meters;
END;
$$ LANGUAGE plpgsql;

-- Function to get field centroid
CREATE OR REPLACE FUNCTION get_field_centroid(field_polygon JSONB)
RETURNS JSONB AS $$
DECLARE
    centroid JSONB;
BEGIN
    -- Mock centroid calculation
    -- In real implementation, would use ST_Centroid from PostGIS
    SELECT jsonb_build_object(
        'latitude', 6.1184,
        'longitude', 100.3685
    ) INTO centroid;

    RETURN centroid;
END;
$$ LANGUAGE plpgsql;

-- Comments for documentation
COMMENT ON TABLE task_locations IS 'Tracks GPS locations for field tasks and activities';
COMMENT ON TABLE field_zones IS 'Defines management zones within agricultural fields';
COMMENT ON TABLE weather_stations IS 'Weather monitoring stations for field areas';
COMMENT ON TABLE irrigation_systems IS 'Maps irrigation infrastructure and coverage areas';
COMMENT ON TABLE soil_samples IS 'Soil analysis data with GPS coordinates';
COMMENT ON TABLE pest_observations IS 'Records pest and disease sightings with location data';
COMMENT ON TABLE equipment_tracking IS 'GPS tracking for farm equipment and vehicles';
COMMENT ON TABLE yield_maps IS 'Spatial yield data by field zones';
COMMENT ON TABLE field_routes IS 'GPS route tracking for field operations';
COMMENT ON TABLE boundary_history IS 'Historical changes to field boundaries';
COMMENT ON TABLE satellite_imagery IS 'Metadata for satellite and aerial imagery';
COMMENT ON TABLE map_layer_configs IS 'Configurable map layers for different visualization needs';
COMMENT ON TABLE user_map_preferences IS 'Saved map views and user preferences';

-- Enable PostGIS extension (required for geospatial functions)
-- CREATE EXTENSION IF NOT EXISTS postgis;