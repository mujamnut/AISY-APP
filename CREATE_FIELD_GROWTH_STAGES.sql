-- Create field_growth_stages table
-- Table untuk tracking pertumbuhan dan progress setiap sawah

CREATE TABLE IF NOT EXISTS field_growth_stages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    crop_type VARCHAR(100) NOT NULL, -- jenis tanaman semasa
    current_stage VARCHAR(100) NOT NULL, -- stage semasa (penyediaan_tanah, penanaman, dll)
    stage_start_date TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    estimated_harvest_date TIMESTAMP WITH TIME ZONE, -- anggaran tarikh tuaian
    days_in_stage INTEGER DEFAULT 0, -- berapa hari dalam stage semasa
    total_progress_percentage INTEGER DEFAULT 0 CHECK (total_progress_percentage >= 0 AND total_progress_percentage <= 100),
    notes TEXT, -- catatan untuk stage semasa
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id)
);

-- Add indexes
CREATE INDEX idx_field_growth_stages_land_id ON field_growth_stages(land_id);
CREATE INDEX idx_field_growth_stages_current_stage ON field_growth_stages(current_stage);
CREATE INDEX idx_field_growth_stages_crop_type ON field_growth_stages(crop_type);
CREATE INDEX idx_field_growth_stages_harvest_date ON field_growth_stages(estimated_harvest_date);

-- Create trigger to update updated_at
CREATE TRIGGER update_field_growth_stages_updated_at
    BEFORE UPDATE ON field_growth_stages
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Create function to calculate progress based on completed tasks
CREATE OR REPLACE FUNCTION calculate_field_progress(land_id_param UUID)
RETURNS INTEGER AS $$
DECLARE
    total_tasks INTEGER;
    completed_tasks INTEGER;
    progress_percentage INTEGER;
BEGIN
    -- Count total tasks for the field
    SELECT COUNT(*) INTO total_tasks
    FROM field_tasks
    WHERE land_id = land_id_param AND status != 'cancelled';

    -- Count completed tasks
    SELECT COUNT(*) INTO completed_tasks
    FROM field_tasks
    WHERE land_id = land_id_param AND status = 'completed';

    -- Calculate percentage
    IF total_tasks = 0 THEN
        RETURN 0;
    ELSE
        progress_percentage := (completed_tasks * 100) / total_tasks;
        RETURN progress_percentage;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Create function to update field growth stage based on progress
CREATE OR REPLACE FUNCTION update_field_growth_stage(land_id_param UUID)
RETURNS VOID AS $$
DECLARE
    current_progress INTEGER;
    crop_type_var VARCHAR(100);
    new_stage VARCHAR(100);
    estimated_days_to_harvest INTEGER;
BEGIN
    -- Get current progress and crop type
    SELECT fgs.total_progress_percentage, fgs.crop_type
    INTO current_progress, crop_type_var
    FROM field_growth_stages fgs
    WHERE fgs.land_id = land_id_param
    ORDER BY fgs.stage_start_date DESC
    LIMIT 1;

    -- Determine new stage based on progress and crop type
    IF crop_type_var = 'padi' THEN
        IF current_progress < 20 THEN
            new_stage := 'penyediaan_tanah';
            estimated_days_to_harvest := 90;
        ELSIF current_progress < 40 THEN
            new_stage := 'penanaman';
            estimated_days_to_harvest := 75;
        ELSIF current_progress < 60 THEN
            new_stage := 'pertumbuhan';
            estimated_days_to_harvest := 60;
        ELSIF current_progress < 80 THEN
            new_stage := 'pembajaan_dan_penjagaan';
            estimated_days_to_harvest := 45;
        ELSIF current_progress < 100 THEN
            new_stage := 'persediaan_tuaian';
            estimated_days_to_harvest := 15;
        ELSE
            new_stage := 'siap_dituai';
            estimated_days_to_harvest := 0;
        END IF;
    ELSIF crop_type_var = 'jagung' THEN
        IF current_progress < 25 THEN
            new_stage := 'penyediaan_tanah';
            estimated_days_to_harvest := 75;
        ELSIF current_progress < 50 THEN
            new_stage := 'penanaman';
            estimated_days_to_harvest := 60;
        ELSIF current_progress < 75 THEN
            new_stage := 'pertumbuhan_dan_pembajaan';
            estimated_days_to_harvest := 30;
        ELSIF current_progress < 100 THEN
            new_stage := 'persediaan_tuaian';
            estimated_days_to_harvest := 10;
        ELSE
            new_stage := 'siap_dituai';
            estimated_days_to_harvest := 0;
        END IF;
    ELSIF crop_type_var = 'sayur' THEN
        IF current_progress < 20 THEN
            new_stage := 'penyediaan_tanah';
            estimated_days_to_harvest := 30;
        ELSIF current_progress < 40 THEN
            new_stage := 'penanaman';
            estimated_days_to_harvest := 25;
        ELSIF current_progress < 70 THEN
            new_stage := 'penjagaan';
            estimated_days_to_harvest := 15;
        ELSIF current_progress < 100 THEN
            new_stage := 'persediaan_tuaian';
            estimated_days_to_harvest := 5;
        ELSE
            new_stage := 'siap_dituai';
            estimated_days_to_harvest := 0;
        END IF;
    ELSE
        -- Default stages for unknown crop types
        IF current_progress < 50 THEN
            new_stage := 'pertumbuhan_awal';
            estimated_days_to_harvest := 60;
        ELSIF current_progress < 100 THEN
            new_stage := 'pertumbuhan_akhir';
            estimated_days_to_harvest := 30;
        ELSE
            new_stage := 'siap_dituai';
            estimated_days_to_harvest := 0;
        END IF;
    END IF;

    -- Update the growth stage if it's different
    UPDATE field_growth_stages
    SET
        current_stage = new_stage,
        estimated_harvest_date = CASE
            WHEN estimated_days_to_harvest > 0
            THEN NOW() + (estimated_days_to_harvest || ' days')::INTERVAL
            ELSE NULL
        END,
        updated_at = NOW()
    WHERE land_id = land_id_param
    AND current_stage != new_stage;

    -- If no record exists, create one
    IF NOT FOUND THEN
        INSERT INTO field_growth_stages (land_id, crop_type, current_stage, estimated_harvest_date)
        VALUES (land_id_param, crop_type_var, new_stage,
                CASE
                    WHEN estimated_days_to_harvest > 0
                    THEN NOW() + (estimated_days_to_harvest || ' days')::INTERVAL
                    ELSE NULL
                END);
    END IF;
END;
$$ LANGUAGE plpgsql;