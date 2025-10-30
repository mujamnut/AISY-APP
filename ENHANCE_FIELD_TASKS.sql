-- Enhanced field_tasks table untuk menyokong sistem task yang lebih advanced
-- This script assumes there's already a tasks table and enhances it

-- First, backup existing tasks if any
CREATE TABLE IF NOT EXISTS tasks_backup AS
SELECT * FROM tasks;

-- Add new columns to existing tasks table
ALTER TABLE tasks
ADD COLUMN IF NOT EXISTS template_id UUID REFERENCES crop_task_templates(id),
ADD COLUMN IF NOT EXISTS task_description TEXT,
ADD COLUMN IF NOT EXISTS sequence_order INTEGER DEFAULT 1,
ADD COLUMN IF NOT EXISTS depends_on UUID REFERENCES tasks(id), -- self-referencing for dependencies
ADD COLUMN IF NOT EXISTS estimated_duration INTEGER DEFAULT 1, -- in hours
ADD COLUMN IF NOT EXISTS actual_duration INTEGER, -- actual time taken in hours
ADD COLUMN IF NOT EXISTS notes TEXT,
ADD COLUMN IF NOT EXISTS photo_evidence TEXT[], -- array of photo URLs
ADD COLUMN IF NOT EXISTS location_coordinates JSONB, -- GPS coordinates where task was completed
ADD COLUMN IF NOT EXISTS priority_level INTEGER DEFAULT 1, -- 1=highest, 5=lowest
ADD COLUMN IF NOT EXISTS weather_condition VARCHAR(100), -- weather during task completion
ADD COLUMN IF NOT EXISTS completion_notes TEXT,
ADD COLUMN IF NOT EXISTS reviewed_by UUID REFERENCES auth.users(id),
ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMP WITH TIME ZONE,
ADD COLUMN IF NOT EXISTS quality_rating INTEGER CHECK (quality_rating >= 1 AND quality_rating <= 5),
ADD COLUMN IF NOT EXISTS auto_generated BOOLEAN DEFAULT false,
ADD COLUMN IF NOT EXISTS is_recurring BOOLEAN DEFAULT false,
ADD COLUMN IF NOT EXISTS recurring_interval INTEGER, -- in days
ADD COLUMN IF NOT EXISTS next_due_date TIMESTAMP WITH TIME ZONE;

-- Update existing column names to be consistent if needed
DO $$
BEGIN
    -- Check if land_id column exists, if not rename from existing column
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'tasks' AND column_name = 'land_id') THEN
        NULL; -- column already exists
    ELSIF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'tasks' AND column_name = 'landId') THEN
        ALTER TABLE tasks RENAME COLUMN landId TO land_id;
    END IF;

    -- Check if assigned_to column exists, if not rename from existing column
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'tasks' AND column_name = 'assigned_to') THEN
        NULL; -- column already exists
    ELSIF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'tasks' AND column_name = 'assignedTo') THEN
        ALTER TABLE tasks RENAME COLUMN assignedTo TO assigned_to;
    END IF;
END $$;

-- Add indexes for performance
CREATE INDEX IF NOT EXISTS idx_tasks_land_id ON tasks(land_id);
CREATE INDEX IF NOT EXISTS idx_tasks_assigned_to ON tasks(assigned_to);
CREATE INDEX IF NOT EXISTS idx_tasks_status ON tasks(status);
CREATE INDEX IF NOT EXISTS idx_tasks_due_date ON tasks(due_date);
CREATE INDEX IF NOT EXISTS idx_tasks_template_id ON tasks(template_id);
CREATE INDEX IF NOT EXISTS idx_tasks_depends_on ON tasks(depends_on);
CREATE INDEX IF NOT EXISTS idx_tasks_priority_level ON tasks(priority_level);
CREATE INDEX IF NOT EXISTS idx_tasks_auto_generated ON tasks(auto_generated);

-- Create task status enum if it doesn't exist
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'task_status') THEN
        CREATE TYPE task_status AS ENUM ('pending', 'in_progress', 'completed', 'overdue', 'cancelled', 'on_hold');
    END IF;
END $$;

-- Update status column to use enum if it's currently just text
-- Note: This might need manual intervention based on current data structure

-- Create trigger function for task status changes
CREATE OR REPLACE FUNCTION task_status_change_trigger()
RETURNS TRIGGER AS $$
BEGIN
    -- When task is completed, update actual duration
    IF OLD.status != 'completed' AND NEW.status = 'completed' THEN
        IF NEW.created_date IS NOT NULL AND NEW.completed_date IS NOT NULL THEN
            NEW.actual_duration := EXTRACT(EPOCH FROM (NEW.completed_date - NEW.created_date)) / 3600;
        END IF;

        -- Trigger dependent tasks
        UPDATE tasks
        SET status = 'pending'
        WHERE depends_on = NEW.id AND status = 'on_hold';

        -- Update field growth stage
        PERFORM update_field_growth_stage(NEW.land_id);
    END IF;

    -- When task starts, set start date if not set
    IF OLD.status != 'in_progress' AND NEW.status = 'in_progress' THEN
        IF NEW.started_at IS NULL THEN
            NEW.started_at = NOW();
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for task changes
DROP TRIGGER IF EXISTS task_change_trigger ON tasks;
CREATE TRIGGER task_change_trigger
    BEFORE UPDATE ON tasks
    FOR EACH ROW EXECUTE FUNCTION task_status_change_trigger();

-- Create function to check if task can be started (dependencies met)
CREATE OR REPLACE FUNCTION can_start_task(task_id_param UUID)
RETURNS BOOLEAN AS $$
DECLARE
    dependency_count INTEGER;
    completed_dependencies INTEGER;
BEGIN
    -- Count total dependencies
    SELECT COUNT(*) INTO dependency_count
    FROM tasks
    WHERE depends_on = task_id_param AND status != 'cancelled';

    -- If no dependencies, can start
    IF dependency_count = 0 THEN
        RETURN TRUE;
    END IF;

    -- Count completed dependencies
    SELECT COUNT(*) INTO completed_dependencies
    FROM tasks
    WHERE depends_on = task_id_param AND status = 'completed';

    -- Can start if all dependencies are completed
    RETURN completed_dependencies = dependency_count;
END;
$$ LANGUAGE plpgsql;

-- Create function to auto-assign tasks to staff based on field assignment
CREATE OR REPLACE FUNCTION auto_assign_task_to_field_staff(task_id_param UUID)
RETURNS UUID AS $$
DECLARE
    assigned_staff_id UUID;
    field_land_id UUID;
BEGIN
    -- Get the land_id for this task
    SELECT land_id INTO field_land_id
    FROM tasks
    WHERE id = task_id_param;

    -- Get the assigned staff for this field
    SELECT assigned_staff_id INTO assigned_staff_id
    FROM lands
    WHERE id = field_land_id;

    -- Update the task assignment
    IF assigned_staff_id IS NOT NULL THEN
        UPDATE tasks
        SET assigned_to = assigned_staff_id
        WHERE id = task_id_param;
    END IF;

    RETURN assigned_staff_id;
END;
$$ LANGUAGE plpgsql;

-- Create view for task summary by field
CREATE OR REPLACE VIEW field_task_summary AS
SELECT
    l.id as land_id,
    l.nama as field_name,
    l.crop_type,
    COUNT(t.id) as total_tasks,
    COUNT(CASE WHEN t.status = 'completed' THEN 1 END) as completed_tasks,
    COUNT(CASE WHEN t.status = 'in_progress' THEN 1 END) as in_progress_tasks,
    COUNT(CASE WHEN t.status = 'pending' THEN 1 END) as pending_tasks,
    COUNT(CASE WHEN t.status = 'overdue' THEN 1 END) as overdue_tasks,
    CASE
        WHEN COUNT(t.id) = 0 THEN 0
        ELSE ROUND((COUNT(CASE WHEN t.status = 'completed' THEN 1 END) * 100.0) / COUNT(t.id), 2)
    END as completion_percentage,
    fgs.current_stage,
    fgs.total_progress_percentage as growth_progress,
    fgs.estimated_harvest_date
FROM lands l
LEFT JOIN tasks t ON l.id = t.land_id AND t.status != 'cancelled'
LEFT JOIN field_growth_stages fgs ON l.id = fgs.land_id
GROUP BY l.id, l.nama, l.crop_type, fgs.current_stage, fgs.total_progress_percentage, fgs.estimated_harvest_date;

-- Create view for staff workload
CREATE OR REPLACE VIEW staff_workload AS
SELECT
    u.id as staff_id,
    u.name as staff_name,
    COUNT(t.id) as total_assigned_tasks,
    COUNT(CASE WHEN t.status = 'completed' THEN 1 END) as completed_tasks,
    COUNT(CASE WHEN t.status = 'in_progress' THEN 1 END) as active_tasks,
    COUNT(CASE WHEN t.status = 'pending' THEN 1 END) as pending_tasks,
    COUNT(CASE WHEN t.status = 'overdue' THEN 1 END) as overdue_tasks,
    COUNT(CASE WHEN t.due_date < CURRENT_DATE AND t.status != 'completed' THEN 1 END) as overdue_today,
    CASE
        WHEN COUNT(t.id) = 0 THEN 0
        ELSE ROUND((COUNT(CASE WHEN t.status = 'completed' THEN 1 END) * 100.0) / COUNT(t.id), 2)
    END as completion_rate
FROM users u
LEFT JOIN tasks t ON u.id = t.assigned_to AND t.status != 'cancelled'
WHERE u.role = 'staff'
GROUP BY u.id, u.name;