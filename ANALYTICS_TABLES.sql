-- Analytics Tables for Field Performance Management
-- These tables support the advanced analytics dashboard

-- Field performance metrics storage
CREATE TABLE IF NOT EXISTS field_performance_metrics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    task_completion_rate DECIMAL(5,2) DEFAULT 0.00,
    on_time_completion_rate DECIMAL(5,2) DEFAULT 0.00,
    average_task_duration DECIMAL(8,2) DEFAULT 0.00,
    estimated_task_duration DECIMAL(8,2) DEFAULT 0.00,
    average_quality_rating DECIMAL(3,2) DEFAULT 0.00,
    total_tasks_completed INTEGER DEFAULT 0,
    total_tasks_assigned INTEGER DEFAULT 0,
    yield_projection_accuracy DECIMAL(5,2) DEFAULT 0.00,
    cost_efficiency DECIMAL(5,2) DEFAULT 0.00,
    resource_utilization DECIMAL(5,2) DEFAULT 0.00,
    days_to_harvest INTEGER DEFAULT 0,
    estimated_yield DECIMAL(10,2) DEFAULT 0.00,
    actual_yield DECIMAL(10,2) DEFAULT 0.00,
    overall_score DECIMAL(5,2) DEFAULT 0.00,
    performance_grade VARCHAR(20) DEFAULT 'C',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_completion_rate CHECK (task_completion_rate >= 0 AND task_completion_rate <= 100),
    CONSTRAINT valid_quality_rating CHECK (average_quality_rating >= 1 AND average_quality_rating <= 5),
    CONSTRAINT valid_efficiency CHECK (cost_efficiency >= 0 AND cost_efficiency <= 100)
);

-- Task efficiency analytics by task type
CREATE TABLE IF NOT EXISTS task_efficiency_metrics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    task_type VARCHAR(100) NOT NULL,
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    completed_count INTEGER DEFAULT 0,
    total_count INTEGER DEFAULT 0,
    average_duration DECIMAL(8,2) DEFAULT 0.00,
    estimated_duration DECIMAL(8,2) DEFAULT 0.00,
    quality_rating DECIMAL(3,2) DEFAULT 0.00,
    completion_rate DECIMAL(5,2) DEFAULT 0.00,
    efficiency_score DECIMAL(5,2) DEFAULT 0.00,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_efficiency_score CHECK (efficiency_score >= 0 AND efficiency_score <= 200)
);

-- Growth stage performance tracking
CREATE TABLE IF NOT EXISTS growth_stage_metrics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    stage_name VARCHAR(100) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE,
    progress_percentage DECIMAL(5,2) DEFAULT 0.00,
    duration INTEGER DEFAULT 0,
    expected_duration INTEGER DEFAULT 0,
    tasks_completed INTEGER DEFAULT 0,
    total_tasks INTEGER DEFAULT 0,
    temperature DECIMAL(5,2) DEFAULT 0.00,
    rainfall DECIMAL(8,2) DEFAULT 0.00,
    fertilizer_applied BOOLEAN DEFAULT FALSE,
    irrigation_completed BOOLEAN DEFAULT FALSE,
    schedule_efficiency DECIMAL(5,2) DEFAULT 0.00,
    task_completion_rate DECIMAL(5,2) DEFAULT 0.00,
    is_on_track BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_progress CHECK (progress_percentage >= 0 AND progress_percentage <= 100),
    CONSTRAINT valid_duration CHECK (duration >= 0 AND expected_duration >= 0)
);

-- Weather impact on agricultural activities
CREATE TABLE IF NOT EXISTS weather_impact_metrics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    date DATE NOT NULL,
    temperature DECIMAL(5,2) DEFAULT 0.00,
    humidity DECIMAL(5,2) DEFAULT 0.00,
    rainfall DECIMAL(8,2) DEFAULT 0.00,
    wind_speed DECIMAL(5,2) DEFAULT 0.00,
    weather_condition VARCHAR(50) DEFAULT 'Unknown',
    workability_score DECIMAL(3,2) DEFAULT 0.00,
    affected_tasks TEXT[], -- Array of task IDs
    productivity_impact DECIMAL(5,2) DEFAULT 0.00,
    weather_quality VARCHAR(20) DEFAULT 'Fair',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_workability CHECK (workability_score >= 0 AND workability_score <= 1),
    CONSTRAINT valid_productivity CHECK (productivity_impact >= -1 AND productivity_impact <= 1)
);

-- Yield projections and analysis
CREATE TABLE IF NOT EXISTS yield_projection_metrics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    projection_date DATE NOT NULL,
    projected_yield DECIMAL(10,2) DEFAULT 0.00,
    confidence_level DECIMAL(3,2) DEFAULT 0.00,
    factors TEXT[], -- Array of factor descriptions
    factor_weights JSONB, -- JSON object for factor weights
    historical_average DECIMAL(10,2) DEFAULT 0.00,
    crop_type VARCHAR(50) NOT NULL,
    days_to_harvest INTEGER DEFAULT 0,
    projection_status VARCHAR(20) DEFAULT 'On Track',
    projection_color VARCHAR(7) DEFAULT '#00BF6D',
    confidence_display VARCHAR(10) DEFAULT '70%',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    CONSTRAINT valid_yield CHECK (projected_yield >= 0),
    CONSTRAINT valid_confidence CHECK (confidence_level >= 0 AND confidence_level <= 1),
    CONSTRAINT valid_days CHECK (days_to_harvest >= 0)
);

-- Analytics cache for offline access
CREATE TABLE IF NOT EXISTS analytics_cache (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID NOT NULL REFERENCES lands(id) ON DELETE CASCADE,
    cache_key VARCHAR(200) NOT NULL,
    cache_data JSONB NOT NULL,
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    UNIQUE(land_id, cache_key)
);

-- Analytics export requests
CREATE TABLE IF NOT EXISTS analytics_export_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    land_id UUID REFERENCES lands(id) ON DELETE CASCADE,
    format VARCHAR(20) NOT NULL, -- 'pdf', 'excel', 'json'
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    status VARCHAR(20) DEFAULT 'pending', -- 'pending', 'processing', 'completed', 'failed'
    file_url TEXT,
    error_message TEXT,
    requested_by UUID REFERENCES users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    completed_at TIMESTAMP WITH TIME ZONE,

    CONSTRAINT valid_format CHECK (format IN ('pdf', 'excel', 'json')),
    CONSTRAINT valid_status CHECK (status IN ('pending', 'processing', 'completed', 'failed'))
);

-- Indexes for better performance
CREATE INDEX IF NOT EXISTS idx_field_performance_metrics_land_period ON field_performance_metrics(land_id, period_start, period_end);
CREATE INDEX IF NOT EXISTS idx_task_efficiency_metrics_land_type ON task_efficiency_metrics(land_id, task_type);
CREATE INDEX IF NOT EXISTS idx_growth_stage_metrics_land_stage ON growth_stage_metrics(land_id, stage_name);
CREATE INDEX IF NOT EXISTS idx_weather_impact_metrics_land_date ON weather_impact_metrics(land_id, date);
CREATE INDEX IF NOT EXISTS idx_yield_projection_metrics_land_date ON yield_projection_metrics(land_id, projection_date);
CREATE INDEX IF NOT EXISTS idx_analytics_cache_expires ON analytics_cache(expires_at);

-- Trigger to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_analytics_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_field_performance_metrics
    BEFORE UPDATE ON field_performance_metrics
    FOR EACH ROW
    EXECUTE FUNCTION update_analytics_timestamp();

CREATE TRIGGER trigger_update_growth_stage_metrics
    BEFORE UPDATE ON growth_stage_metrics
    FOR EACH ROW
    EXECUTE FUNCTION update_analytics_timestamp();

-- Function to calculate field performance metrics automatically
CREATE OR REPLACE FUNCTION calculate_field_performance_metrics(
    p_land_id UUID,
    p_period_start DATE,
    p_period_end DATE
)
RETURNS UUID AS $$
DECLARE
    v_metric_id UUID;
    v_task_completion_rate DECIMAL;
    v_on_time_completion_rate DECIMAL;
    v_average_quality_rating DECIMAL;
    v_total_tasks_completed INTEGER;
    v_total_tasks_assigned INTEGER;
    v_overall_score DECIMAL;
    v_performance_grade VARCHAR(20);
BEGIN
    -- Calculate task metrics
    SELECT
        COUNT(CASE WHEN status = 'completed' THEN 1 END)::DECIMAL / COUNT(*) * 100,
        COUNT(CASE WHEN status = 'completed' AND completed_date <= due_date THEN 1 END)::DECIMAL / COUNT(CASE WHEN status = 'completed' THEN 1 END) * 100,
        COALESCE(AVG(quality_rating), 0),
        COUNT(CASE WHEN status = 'completed' THEN 1 END),
        COUNT(*)
    INTO
        v_task_completion_rate,
        v_on_time_completion_rate,
        v_average_quality_rating,
        v_total_tasks_completed,
        v_total_tasks_assigned
    FROM enhanced_field_tasks
    WHERE land_id = p_land_id
    AND created_date >= p_period_start
    AND created_date <= p_period_end;

    -- Calculate overall score
    v_overall_score = (
        (v_task_completion_rate * 0.3) +
        (v_on_time_completion_rate * 0.2) +
        (v_average_quality_rating * 20 * 0.2) +
        (85 * 0.3) -- Default yield projection accuracy
    );

    -- Determine performance grade
    IF v_overall_score >= 90 THEN
        v_performance_grade := 'A+ (Excellent)';
    ELSIF v_overall_score >= 80 THEN
        v_performance_grade := 'A (Very Good)';
    ELSIF v_overall_score >= 70 THEN
        v_performance_grade := 'B+ (Good)';
    ELSIF v_overall_score >= 60 THEN
        v_performance_grade := 'B (Average)';
    ELSIF v_overall_score >= 50 THEN
        v_performance_grade := 'C (Below Average)';
    ELSE
        v_performance_grade := 'D (Needs Improvement)';
    END IF;

    -- Insert or update metrics
    INSERT INTO field_performance_metrics (
        land_id,
        period_start,
        period_end,
        task_completion_rate,
        on_time_completion_rate,
        average_quality_rating,
        total_tasks_completed,
        total_tasks_assigned,
        overall_score,
        performance_grade
    ) VALUES (
        p_land_id,
        p_period_start,
        p_period_end,
        v_task_completion_rate,
        v_on_time_completion_rate,
        v_average_quality_rating,
        v_total_tasks_completed,
        v_total_tasks_assigned,
        v_overall_score,
        v_performance_grade
    )
    ON CONFLICT (land_id, period_start, period_end)
    DO UPDATE SET
        task_completion_rate = v_task_completion_rate,
        on_time_completion_rate = v_on_time_completion_rate,
        average_quality_rating = v_average_quality_rating,
        total_tasks_completed = v_total_tasks_completed,
        total_tasks_assigned = v_total_tasks_assigned,
        overall_score = v_overall_score,
        performance_grade = v_performance_grade,
        updated_at = NOW()
    RETURNING id INTO v_metric_id;

    RETURN v_metric_id;
END;
$$ LANGUAGE plpgsql;

-- Function to generate daily analytics for all active fields
CREATE OR REPLACE FUNCTION generate_daily_analytics()
RETURNS VOID AS $$
DECLARE
    field_record RECORD;
BEGIN
    FOR field_record IN
        SELECT id FROM lands WHERE status = 'active'
    LOOP
        PERFORM calculate_field_performance_metrics(
            field_record.id,
            CURRENT_DATE - INTERVAL '30 days',
            CURRENT_DATE
        );
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Create a scheduled job (requires pg_cron extension)
-- SELECT cron.schedule('generate-daily-analytics', '0 2 * * *', 'SELECT generate_daily_analytics();');

-- Comments for documentation
COMMENT ON TABLE field_performance_metrics IS 'Stores comprehensive performance metrics for agricultural fields';
COMMENT ON TABLE task_efficiency_metrics IS 'Tracks efficiency metrics by task type';
COMMENT ON TABLE growth_stage_metrics IS 'Monitors growth stage performance and timing';
COMMENT ON TABLE weather_impact_metrics IS 'Records weather conditions and their impact on field activities';
COMMENT ON TABLE yield_projection_metrics IS 'Stores yield projections and confidence levels';
COMMENT ON TABLE analytics_cache IS 'Caches analytics data for offline access';
COMMENT ON TABLE analytics_export_requests IS 'Tracks data export requests and their status';