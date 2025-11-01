-- Seasonal flow schema and automation (lands + tasks)
-- This migration is idempotent; use IF NOT EXISTS where possible

-- 1) Extend lands table with season fields
ALTER TABLE IF EXISTS public.lands
  ADD COLUMN IF NOT EXISTS owner_id uuid,
  ADD COLUMN IF NOT EXISTS start_date timestamptz,
  ADD COLUMN IF NOT EXISTS end_date timestamptz,
  ADD COLUMN IF NOT EXISTS current_phase text,
  ADD COLUMN IF NOT EXISTS progress_percent numeric DEFAULT 0,
  ADD COLUMN IF NOT EXISTS lifecycle_status text,
  ADD COLUMN IF NOT EXISTS last_phase_update timestamptz,
  ADD COLUMN IF NOT EXISTS estimated_harvest_date date,
  ADD COLUMN IF NOT EXISTS forecast_completion_date date;

-- 2) Extend tasks table for seasonal phases
ALTER TABLE IF EXISTS public.tasks
  ADD COLUMN IF NOT EXISTS land_id uuid,
  ADD COLUMN IF NOT EXISTS phase int,
  ADD COLUMN IF NOT EXISTS done_at timestamptz,
  ADD COLUMN IF NOT EXISTS percent_done numeric,
  ADD COLUMN IF NOT EXISTS requires_proof boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS proof_url text,
  ADD COLUMN IF NOT EXISTS updated_at timestamptz;

-- 2b) Phase configuration table (weights + SLA days)
CREATE TABLE IF NOT EXISTS public.phase_config (
  phase int PRIMARY KEY,
  label text,
  weight numeric NOT NULL DEFAULT 0.25,
  sla_days int,
  active boolean NOT NULL DEFAULT true,
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Seed defaults (idempotent)
INSERT INTO public.phase_config (phase, label, weight, sla_days, active)
VALUES
  (1, 'penyediaan_tanah', 0.15, 14, true),
  (2, 'penanaman',       0.35, 21, true),
  (3, 'penjagaan',       0.40, 60, true),
  (4, 'penuaian',        0.10, 10, true)
ON CONFLICT (phase) DO NOTHING;

-- 2c) Task templates per phase (configurable)
CREATE TABLE IF NOT EXISTS public.task_templates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  phase int NOT NULL,
  crop_type text,
  title text NOT NULL,
  description text,
  due_offset_days int NOT NULL DEFAULT 7,
  requires_proof boolean NOT NULL DEFAULT false,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_task_templates_phase ON public.task_templates(phase);
CREATE INDEX IF NOT EXISTS idx_task_templates_crop ON public.task_templates(crop_type);

-- Seed minimal templates if table is empty (idempotent insert)
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.task_templates) THEN
    INSERT INTO public.task_templates(phase, crop_type, title, description, due_offset_days, requires_proof, active)
    VALUES
      (1, NULL, 'Bersihkan parit', 'Pembersihan sistem saliran', 3, false, true),
      (1, NULL, 'Bajak tanah', 'Pembajakan dan perataan tanah', 7, false, true),
      (1, NULL, 'Rendam benih', 'Rendam dan rawat benih padi', 10, false, true),
      (1, NULL, 'Semai benih', 'Penyemaian benih di tapak semaian', 14, false, true),
      (2, NULL, 'Pindah anak padi', 'Penanaman di sawah', 7, true, true),
      (2, NULL, 'Sahkan penanaman', 'Semak penanaman dan foto', 10, true, true),
      (3, NULL, 'Pembajaan 1', 'Pembajaan minggu 9', 3, false, true),
      (3, NULL, 'Kawalan rumpai', 'Rumpai dan serangga', 10, false, true),
      (4, NULL, 'Pantau kematangan', 'Pantau penuaian', 7, false, true),
      (4, NULL, 'Tuai hasil', 'Penuaian dan timbang', 14, true, true);
  END IF;
END $$;

-- Generator: create tasks from templates for a given phase
CREATE OR REPLACE FUNCTION public.generate_phase_tasks(p_land_id uuid, p_phase int)
RETURNS void AS $$
DECLARE
  v_crop text;
  v_cnt int := 0;
BEGIN
  SELECT crop_type INTO v_crop FROM public.lands WHERE id = p_land_id;

  -- Insert from templates (prefer crop-specific, then generic) with DISTINCT ON(title)
  INSERT INTO public.tasks(id, land_id, title, description, status, assigned_to, phase, due_date, created_at, requires_proof)
  SELECT gen_random_uuid(), p_land_id, picked.title, picked.description, 'pending', public.get_random_staff(), p_phase,
         now() + make_interval(days := GREATEST(0, COALESCE(picked.due_offset_days, 7))::int), now(), picked.requires_proof
  FROM (
    SELECT DISTINCT ON (title) *
    FROM (
      SELECT *, 0 AS pref FROM public.task_templates
        WHERE active = true AND phase = p_phase AND crop_type = v_crop
      UNION ALL
      SELECT *, 1 AS pref FROM public.task_templates
        WHERE active = true AND phase = p_phase AND crop_type IS NULL
    ) t
    ORDER BY title, pref
  ) picked;

  GET DIAGNOSTICS v_cnt = ROW_COUNT;
  IF v_cnt > 0 THEN
    RETURN;
  END IF;

  -- Fallback to hardcoded defaults when no templates exist
  IF p_phase = 1 THEN
    INSERT INTO public.tasks (id, land_id, title, description, status, assigned_to, phase, due_date, created_at)
    VALUES
      (gen_random_uuid(), p_land_id, 'Bersihkan parit', 'Pembersihan sistem saliran', 'pending', public.get_random_staff(), 1, now() + interval '3 days', now()),
      (gen_random_uuid(), p_land_id, 'Bajak tanah', 'Pembajakan dan perataan tanah', 'pending', public.get_random_staff(), 1, now() + interval '7 days', now()),
      (gen_random_uuid(), p_land_id, 'Rendam benih', 'Rendam dan rawat benih padi', 'pending', public.get_random_staff(), 1, now() + interval '10 days', now()),
      (gen_random_uuid(), p_land_id, 'Semai benih', 'Penyemaian benih di tapak semaian', 'pending', public.get_random_staff(), 1, now() + interval '14 days', now());
  ELSIF p_phase = 2 THEN
    INSERT INTO public.tasks (id, land_id, title, description, status, assigned_to, phase, due_date, created_at)
    VALUES
      (gen_random_uuid(), p_land_id, 'Pindah anak padi', 'Penanaman di sawah', 'pending', public.get_random_staff(), 2, now() + interval '7 days', now()),
      (gen_random_uuid(), p_land_id, 'Sahkan penanaman', 'Semak penanaman dan foto', 'pending', public.get_random_staff(), 2, now() + interval '10 days', now());
  ELSIF p_phase = 3 THEN
    INSERT INTO public.tasks (id, land_id, title, description, status, assigned_to, phase, due_date, created_at)
    VALUES
      (gen_random_uuid(), p_land_id, 'Pembajaan 1', 'Pembajaan minggu 9', 'pending', public.get_random_staff(), 3, now() + interval '3 days', now()),
      (gen_random_uuid(), p_land_id, 'Kawalan rumpai', 'Rumpai dan serangga', 'pending', public.get_random_staff(), 3, now() + interval '10 days', now());
  ELSIF p_phase = 4 THEN
    INSERT INTO public.tasks (id, land_id, title, description, status, assigned_to, phase, due_date, created_at)
    VALUES
      (gen_random_uuid(), p_land_id, 'Pantau kematangan', 'Pantau penuaian', 'pending', public.get_random_staff(), 4, now() + interval '7 days', now()),
      (gen_random_uuid(), p_land_id, 'Tuai hasil', 'Penuaian dan timbang', 'pending', public.get_random_staff(), 4, now() + interval '14 days', now());
  END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- 3) Helper: recalc progress for a land
CREATE OR REPLACE FUNCTION public.recalc_land_progress(p_land_id uuid)
RETURNS void AS $$
DECLARE
  -- Phase weights (sum = 1.0)
  w1 numeric := 0.15; -- penyediaan (default)
  w2 numeric := 0.35; -- penanaman (default)
  w3 numeric := 0.40; -- penjagaan (default)
  w4 numeric := 0.10; -- penuaian (default)
  s1 numeric := 0; s2 numeric := 0; s3 numeric := 0; s4 numeric := 0; -- scores per phase (0..1)
  v_progress numeric := 0;
  v_prev numeric := NULL;
  p_first numeric := NULL; p_last numeric := NULL;
  t_first timestamptz := NULL; t_last timestamptz := NULL;
  v_days numeric := NULL; v_vel numeric := NULL; v_days_remain numeric := NULL; v_forecast date := NULL;
BEGIN
  -- Read dynamic weights from phase_config when available
  SELECT COALESCE(weight, w1) INTO w1 FROM public.phase_config WHERE phase=1 AND active LIMIT 1;
  SELECT COALESCE(weight, w2) INTO w2 FROM public.phase_config WHERE phase=2 AND active LIMIT 1;
  SELECT COALESCE(weight, w3) INTO w3 FROM public.phase_config WHERE phase=3 AND active LIMIT 1;
  SELECT COALESCE(weight, w4) INTO w4 FROM public.phase_config WHERE phase=4 AND active LIMIT 1;
  -- Score per phase: (completed + sum(partial)) / total, excluding cancelled
  WITH t1 AS (
    SELECT
      COALESCE((
        SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END)::numeric +
        SUM(CASE WHEN status = 'in_progress' THEN COALESCE(percent_done,0)::numeric/100 ELSE 0 END)
      ) / NULLIF(COUNT(*),0)::numeric, 0) AS score
    FROM public.tasks
    WHERE land_id = p_land_id AND phase = 1 AND status <> 'cancelled'
  ) SELECT score INTO s1 FROM t1;

  WITH t2 AS (
    SELECT
      COALESCE((
        SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END)::numeric +
        SUM(CASE WHEN status = 'in_progress' THEN COALESCE(percent_done,0)::numeric/100 ELSE 0 END)
      ) / NULLIF(COUNT(*),0)::numeric, 0) AS score
    FROM public.tasks
    WHERE land_id = p_land_id AND phase = 2 AND status <> 'cancelled'
  ) SELECT score INTO s2 FROM t2;

  WITH t3 AS (
    SELECT
      COALESCE((
        SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END)::numeric +
        SUM(CASE WHEN status = 'in_progress' THEN COALESCE(percent_done,0)::numeric/100 ELSE 0 END)
      ) / NULLIF(COUNT(*),0)::numeric, 0) AS score
    FROM public.tasks
    WHERE land_id = p_land_id AND phase = 3 AND status <> 'cancelled'
  ) SELECT score INTO s3 FROM t3;

  WITH t4 AS (
    SELECT
      COALESCE((
        SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END)::numeric +
        SUM(CASE WHEN status = 'in_progress' THEN COALESCE(percent_done,0)::numeric/100 ELSE 0 END)
      ) / NULLIF(COUNT(*),0)::numeric, 0) AS score
    FROM public.tasks
    WHERE land_id = p_land_id AND phase = 4 AND status <> 'cancelled'
  ) SELECT score INTO s4 FROM t4;

  v_progress := 100.0 * (w1*s1 + w2*s2 + w3*s3 + w4*s4);

  -- Previous progress for logging
  SELECT progress_percent INTO v_prev FROM public.lands WHERE id = p_land_id;

  UPDATE public.lands
    SET progress_percent = v_progress
  WHERE id = p_land_id;

  -- Progress log (only when changed by >= 0.1%)
  IF v_prev IS NULL OR abs(v_progress - v_prev) >= 0.1 THEN
    INSERT INTO public.progress_logs(land_id, progress, note)
    VALUES(p_land_id, v_progress, NULL);
  END IF;

  -- Forecast completion using last 14 days trend
  WITH w AS (
    SELECT progress, created_at
    FROM public.progress_logs
    WHERE land_id = p_land_id AND created_at >= now() - interval '14 days'
    ORDER BY created_at
  )
  SELECT 
    (SELECT progress FROM w ORDER BY created_at ASC LIMIT 1),
    (SELECT progress FROM w ORDER BY created_at DESC LIMIT 1),
    (SELECT created_at FROM w ORDER BY created_at ASC LIMIT 1),
    (SELECT created_at FROM w ORDER BY created_at DESC LIMIT 1)
  INTO p_first, p_last, t_first, t_last;

  IF p_first IS NOT NULL AND p_last IS NOT NULL AND t_first IS NOT NULL AND t_last IS NOT NULL AND t_last > t_first THEN
    v_days := EXTRACT(EPOCH FROM (t_last - t_first)) / 86400.0;
    IF v_days > 0 THEN
      v_vel := (p_last - p_first) / v_days; -- percent per day
      IF v_vel > 0 AND v_progress < 100 THEN
        v_days_remain := (100.0 - v_progress) / v_vel;
        -- make_interval expects integer days; cast ceil() to int and use named or positional args
        v_forecast := (now() + make_interval(days := CEIL(v_days_remain)::int))::date;
      ELSE
        v_forecast := NULL;
      END IF;
    END IF;
  END IF;

  UPDATE public.lands
    SET forecast_completion_date = v_forecast
  WHERE id = p_land_id;
END;
$$ LANGUAGE plpgsql;

-- 4) Trigger on tasks to update progress automatically
CREATE OR REPLACE FUNCTION public.trg_tasks_change()
RETURNS trigger AS $$
BEGIN
  -- BEFORE UPDATE handler is separate (set done_at). This function is AFTER trigger.
  -- INSERT: recalc only
  IF TG_OP = 'INSERT' THEN
    IF NEW.land_id IS NOT NULL THEN
      PERFORM public.recalc_land_progress(NEW.land_id);
    END IF;
    RETURN NEW;
  END IF;

  -- UPDATE: recalc on status/phase change; auto-advance only when status becomes completed
  IF TG_OP = 'UPDATE' THEN
    IF NEW.land_id IS NOT NULL THEN
      IF (OLD.status IS DISTINCT FROM NEW.status) THEN
        PERFORM public.recalc_land_progress(NEW.land_id);
        IF NEW.status = 'completed' THEN
          PERFORM public.auto_advance_phase(NEW.land_id);
        END IF;
      ELSIF (OLD.phase IS DISTINCT FROM NEW.phase) OR (OLD.land_id IS DISTINCT FROM NEW.land_id) OR (OLD.percent_done IS DISTINCT FROM NEW.percent_done) THEN
        PERFORM public.recalc_land_progress(NEW.land_id);
      END IF;
    END IF;
    RETURN NEW;
  END IF;

  -- DELETE: recalc + try advance (in case last task removed)
  IF TG_OP = 'DELETE' THEN
    IF OLD.land_id IS NOT NULL THEN
      PERFORM public.recalc_land_progress(OLD.land_id);
      PERFORM public.auto_advance_phase(OLD.land_id);
    END IF;
    RETURN OLD;
  END IF;

  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tasks_after_update_progress ON public.tasks;
CREATE TRIGGER tasks_after_update_progress
AFTER INSERT OR UPDATE OR DELETE ON public.tasks
FOR EACH ROW
EXECUTE FUNCTION public.trg_tasks_change();

-- Ensure done_at is set automatically when status changes to completed
CREATE OR REPLACE FUNCTION public.trg_tasks_set_done_at()
RETURNS trigger AS $$
BEGIN
  IF TG_OP = 'UPDATE' THEN
    -- Quality gate: if requires_proof, ensure proof_url exists before allowing completion
    IF NEW.status = 'completed' AND COALESCE(NEW.requires_proof,false) = true AND (NEW.proof_url IS NULL OR length(trim(NEW.proof_url)) = 0) THEN
      RAISE EXCEPTION 'Task requires proof before completion';
    END IF;
    IF NEW.status = 'completed' AND (OLD.status IS DISTINCT FROM NEW.status) AND NEW.done_at IS NULL THEN
      NEW.done_at := now();
    END IF;
    -- Touch updated_at on any update
    NEW.updated_at := now();
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tasks_before_update_set_done_at ON public.tasks;
CREATE TRIGGER tasks_before_update_set_done_at
BEFORE UPDATE ON public.tasks
FOR EACH ROW
EXECUTE FUNCTION public.trg_tasks_set_done_at();

-- 5) Start season: set phase and generate phase-1 tasks
CREATE OR REPLACE FUNCTION public.start_season(p_land_id uuid)
RETURNS void AS $$
DECLARE
  v_exists int;
  v_staff uuid;
BEGIN
  -- Set season fields on land
  UPDATE public.lands
     SET start_date = COALESCE(start_date, now()),
         current_phase = COALESCE(current_phase, 'penyediaan_tanah'),
         lifecycle_status = COALESCE(lifecycle_status, 'active'),
         last_phase_update = now()
   WHERE id = p_land_id;

  -- Only generate tasks if none exist for this land
  SELECT count(*) INTO v_exists FROM public.tasks WHERE land_id = p_land_id;
  IF v_exists = 0 THEN
    PERFORM public.generate_phase_tasks(p_land_id, 1);
  END IF;

  -- Recalc progress after insertion
  PERFORM public.recalc_land_progress(p_land_id);
END;
$$ LANGUAGE plpgsql;

-- 6) Auto-advance phase if all tasks of current phase are completed
CREATE OR REPLACE FUNCTION public.auto_advance_phase(p_land_id uuid)
RETURNS void AS $$
DECLARE
  v_unfinished_min int;
  v_max int;
  v_next int;
  v_exists int;
  v_label text;
BEGIN
  -- The current working phase is the minimal phase that still has unfinished tasks
  SELECT MIN(phase) INTO v_unfinished_min FROM public.tasks WHERE land_id = p_land_id AND status NOT IN ('completed','cancelled');
  SELECT MAX(phase) INTO v_max FROM public.tasks WHERE land_id = p_land_id;

  IF v_unfinished_min IS NOT NULL THEN
    -- Set current_phase to the unfinished phase label
    v_label := CASE v_unfinished_min
      WHEN 1 THEN 'penyediaan_tanah'
      WHEN 2 THEN 'penanaman'
      WHEN 3 THEN 'penjagaan'
      WHEN 4 THEN 'penuaian'
      ELSE 'pasca_penuaian'
    END;
    UPDATE public.lands
      SET current_phase = v_label,
          last_phase_update = now()
    WHERE id = p_land_id
      AND (current_phase IS DISTINCT FROM v_label);
    RETURN;
  END IF;

  -- All existing tasks are completed; compute the next phase after the max phase present
  IF v_max IS NULL THEN
    RETURN; -- no tasks at all
  END IF;

  v_next := CASE v_max WHEN 1 THEN 2 WHEN 2 THEN 3 WHEN 3 THEN 4 ELSE NULL END;
  v_label := CASE v_max
      WHEN 1 THEN 'penanaman'      -- move to phase 2 label
      WHEN 2 THEN 'penjagaan'      -- move to phase 3 label
      WHEN 3 THEN 'penuaian'       -- move to phase 4 label
      ELSE 'pasca_penuaian'
    END;

  UPDATE public.lands
    SET current_phase = v_label,
        last_phase_update = now()
  WHERE id = p_land_id
    AND (current_phase IS DISTINCT FROM v_label);

  IF v_next IS NULL THEN
    -- already at/after phase 4; finalize season
    UPDATE public.lands
      SET current_phase = 'pasca_penuaian',
          lifecycle_status = COALESCE(lifecycle_status, 'complete'),
          end_date = COALESCE(end_date, now()),
          last_phase_update = now(),
          progress_percent = 100
    WHERE id = p_land_id;
    RETURN;
  END IF;

  SELECT COUNT(*) INTO v_exists FROM public.tasks WHERE land_id = p_land_id AND phase = v_next;
  IF v_exists = 0 THEN
    PERFORM public.generate_phase_tasks(p_land_id, v_next);
  END IF;
END;
$$ LANGUAGE plpgsql;

-- Helper: pick a random staff user id (returns NULL if none). If only one staff exists, that one is returned.
CREATE OR REPLACE FUNCTION public.get_random_staff()
RETURNS uuid AS $$
  SELECT id::uuid
  FROM public.users
  WHERE role = 'staff'
  ORDER BY random()
  LIMIT 1;
$$ LANGUAGE sql STABLE;

-- 7) Notifications on task completion and phase advancement
CREATE OR REPLACE FUNCTION public.notify_task_completed()
RETURNS trigger AS $$
DECLARE
  v_owner uuid;
  v_title text;
  v_msg text;
BEGIN
  IF TG_OP = 'UPDATE' AND NEW.status = 'completed' AND (OLD.status IS DISTINCT FROM NEW.status) THEN
    SELECT owner_id INTO v_owner FROM public.lands WHERE id = NEW.land_id;
    IF v_owner IS NOT NULL THEN
      v_title := 'Tugasan Selesai';
      v_msg := COALESCE(NEW.title, 'Tugasan') || ' telah diselesaikan.';
      INSERT INTO public.notifications (receiver_id, title, message, type, created_at)
      VALUES (v_owner, v_title, v_msg, 'success', now());
    END IF;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_notify_task_completed ON public.tasks;
CREATE TRIGGER trg_notify_task_completed
AFTER UPDATE ON public.tasks
FOR EACH ROW
EXECUTE FUNCTION public.notify_task_completed();

CREATE OR REPLACE FUNCTION public.notify_phase_advanced()
RETURNS trigger AS $$
DECLARE
  v_owner uuid;
  v_title text;
  v_msg text;
BEGIN
  IF TG_OP = 'UPDATE' AND (OLD.current_phase IS DISTINCT FROM NEW.current_phase) THEN
    SELECT owner_id INTO v_owner FROM public.lands WHERE id = NEW.id;
    IF v_owner IS NOT NULL THEN
      v_title := 'Fasa Bertukar';
      v_msg := 'Fasa baharu: ' || COALESCE(NEW.current_phase, '');
      INSERT INTO public.notifications (receiver_id, title, message, type, created_at)
      VALUES (v_owner, v_title, v_msg, 'info', now());
    END IF;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_notify_phase_advanced ON public.lands;
CREATE TRIGGER trg_notify_phase_advanced
AFTER UPDATE ON public.lands
FOR EACH ROW
EXECUTE FUNCTION public.notify_phase_advanced();

-- 7b) Batch RPC to recalc progress and auto-advance for all lands (for schedulers)
CREATE OR REPLACE FUNCTION public.recalc_and_advance_all()
RETURNS json AS $$
DECLARE
  r record;
  processed int := 0;
BEGIN
  FOR r IN SELECT id FROM public.lands LOOP
    PERFORM public.recalc_land_progress(r.id);
    PERFORM public.auto_advance_phase(r.id);
    processed := processed + 1;
  END LOOP;
  RETURN json_build_object('processed', processed);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- 11) Progress logs table for historical tracking
CREATE TABLE IF NOT EXISTS public.progress_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  land_id uuid NOT NULL REFERENCES public.lands(id) ON DELETE CASCADE,
  progress numeric NOT NULL,
  note text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_progress_logs_land ON public.progress_logs(land_id);
CREATE INDEX IF NOT EXISTS idx_progress_logs_created ON public.progress_logs(created_at);

-- 12) Cron configuration (admin-tunable thresholds)
CREATE TABLE IF NOT EXISTS public.cron_config (
  id int PRIMARY KEY DEFAULT 1,
  progress_alert_min int NOT NULL DEFAULT 20,
  progress_alert_days int NOT NULL DEFAULT 14,
  load_alert_threshold int NOT NULL DEFAULT 10,
  due_reminder_hours text NOT NULL DEFAULT '24,4',
  nudge_days int NOT NULL DEFAULT 3,
  min_progress_nudge int NOT NULL DEFAULT 10,
  updated_at timestamptz NOT NULL DEFAULT now()
);
INSERT INTO public.cron_config(id) VALUES (1)
ON CONFLICT (id) DO NOTHING;

-- Index for notifications consumption
CREATE INDEX IF NOT EXISTS idx_notifications_receiver_time ON public.notifications(receiver_id, created_at);

-- 8) Field logs table (for staff observations)
CREATE TABLE IF NOT EXISTS public.field_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  land_id uuid NOT NULL REFERENCES public.lands(id) ON DELETE CASCADE,
  staff_user_id uuid NOT NULL,
  date date NOT NULL DEFAULT (now()::date),
  observation text NOT NULL,
  issue_type text,
  photo_url text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_field_logs_land ON public.field_logs(land_id);
CREATE INDEX IF NOT EXISTS idx_field_logs_staff ON public.field_logs(staff_user_id);
CREATE INDEX IF NOT EXISTS idx_field_logs_date ON public.field_logs(date);

-- 8b) RLS for field_logs
ALTER TABLE IF EXISTS public.field_logs ENABLE ROW LEVEL SECURITY;
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='field_logs' AND policyname='fl_select') THEN
    DROP POLICY "fl_select" ON public.field_logs;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='field_logs' AND policyname='fl_insert_staff') THEN
    DROP POLICY "fl_insert_staff" ON public.field_logs;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='field_logs' AND policyname='fl_update_owner') THEN
    DROP POLICY "fl_update_owner" ON public.field_logs;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='field_logs' AND policyname='fl_delete_admin') THEN
    DROP POLICY "fl_delete_admin" ON public.field_logs;
  END IF;
END $$;

-- Read: admin, owner of land, assigned_staff of land, or the staff who created the log
CREATE POLICY "fl_select" ON public.field_logs
  FOR SELECT USING (
    auth.uid() IS NOT NULL AND (
      public.is_admin() OR
      staff_user_id = auth.uid() OR
      EXISTS (
        SELECT 1 FROM public.lands l WHERE l.id = land_id
          AND (l.owner_id = auth.uid() OR l.assigned_staff_id = auth.uid())
      )
    )
  );
-- Insert: staff create own logs only
CREATE POLICY "fl_insert_staff" ON public.field_logs
  FOR INSERT WITH CHECK (staff_user_id = auth.uid());
-- Update: admin or the staff who authored it
CREATE POLICY "fl_update_owner" ON public.field_logs
  FOR UPDATE USING (public.is_admin() OR staff_user_id = auth.uid()) WITH CHECK (public.is_admin() OR staff_user_id = auth.uid());
-- Delete: admin only
CREATE POLICY "fl_delete_admin" ON public.field_logs
  FOR DELETE USING (public.is_admin());

-- 9) Create storage bucket for field logs (idempotent)
DO $$
BEGIN
  -- Create storage bucket by inserting into storage.buckets (compatible with all versions)
  IF NOT EXISTS (SELECT 1 FROM storage.buckets WHERE id = 'field-logs') THEN
    INSERT INTO storage.buckets (id, name, public)
    VALUES ('field-logs', 'field-logs', true)
    ON CONFLICT (id) DO NOTHING;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM storage.buckets WHERE id = 'task-proofs') THEN
    INSERT INTO storage.buckets (id, name, public)
    VALUES ('task-proofs', 'task-proofs', true)
    ON CONFLICT (id) DO NOTHING;
  END IF;
END $$;

-- 10) Storage policies for field-logs bucket (public read, staff manage own folder)
-- Public read access for field-logs
DROP POLICY IF EXISTS "Public Read field-logs" ON storage.objects;
CREATE POLICY "Public Read field-logs" ON storage.objects
  FOR SELECT USING (bucket_id = 'field-logs');

-- Authenticated users can upload/update/delete within their own folder: {uid}/...
DROP POLICY IF EXISTS "Auth insert own field-logs" ON storage.objects;
CREATE POLICY "Auth insert own field-logs" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'field-logs' AND split_part(name, '/', 1) = auth.uid()::text
  );

DROP POLICY IF EXISTS "Auth update own field-logs" ON storage.objects;
CREATE POLICY "Auth update own field-logs" ON storage.objects
  FOR UPDATE USING (
    bucket_id = 'field-logs' AND split_part(name, '/', 1) = auth.uid()::text
  ) WITH CHECK (
    bucket_id = 'field-logs' AND split_part(name, '/', 1) = auth.uid()::text
  );

DROP POLICY IF EXISTS "Auth delete own field-logs" ON storage.objects;
CREATE POLICY "Auth delete own field-logs" ON storage.objects
  FOR DELETE USING (
    bucket_id = 'field-logs' AND split_part(name, '/', 1) = auth.uid()::text
  );

-- Public read access for task-proofs
DROP POLICY IF EXISTS "Public Read task-proofs" ON storage.objects;
CREATE POLICY "Public Read task-proofs" ON storage.objects
  FOR SELECT USING (bucket_id = 'task-proofs');

-- Authenticated users can manage their own folder for task-proofs
DROP POLICY IF EXISTS "Auth insert own task-proofs" ON storage.objects;
CREATE POLICY "Auth insert own task-proofs" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'task-proofs' AND split_part(name, '/', 1) = auth.uid()::text
  );

DROP POLICY IF EXISTS "Auth update own task-proofs" ON storage.objects;
CREATE POLICY "Auth update own task-proofs" ON storage.objects
  FOR UPDATE USING (
    bucket_id = 'task-proofs' AND split_part(name, '/', 1) = auth.uid()::text
  ) WITH CHECK (
    bucket_id = 'task-proofs' AND split_part(name, '/', 1) = auth.uid()::text
  );

DROP POLICY IF EXISTS "Auth delete own task-proofs" ON storage.objects;
CREATE POLICY "Auth delete own task-proofs" ON storage.objects
  FOR DELETE USING (
    bucket_id = 'task-proofs' AND split_part(name, '/', 1) = auth.uid()::text
  );
-- Ensure pgcrypto for gen_random_uuid
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- RLS & Security Helpers -----------------------------------------------
-- Lightweight role getter for app
CREATE OR REPLACE FUNCTION public.get_user_role()
RETURNS text AS $$
  SELECT lower(role)::text FROM public.users WHERE id = auth.uid();
$$ LANGUAGE sql SECURITY DEFINER SET search_path = public;
-- Determine if current auth user is admin based on public.users.role
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean AS $$
  SELECT COALESCE((SELECT lower(role) FROM public.users WHERE id = auth.uid()), '') = 'admin';
$$ LANGUAGE sql STABLE;

-- Enable row level security on tasks and add policies
ALTER TABLE IF EXISTS public.tasks ENABLE ROW LEVEL SECURITY;

-- Drop existing policies to avoid duplicates on re-run
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='tasks' AND policyname='tasks_select_authenticated') THEN
    DROP POLICY "tasks_select_authenticated" ON public.tasks;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='tasks' AND policyname='tasks_insert_admin') THEN
    DROP POLICY "tasks_insert_admin" ON public.tasks;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='tasks' AND policyname='tasks_update_admin') THEN
    DROP POLICY "tasks_update_admin" ON public.tasks;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='tasks' AND policyname='tasks_update_staff') THEN
    DROP POLICY "tasks_update_staff" ON public.tasks;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='tasks' AND policyname='tasks_delete_admin') THEN
    DROP POLICY "tasks_delete_admin" ON public.tasks;
  END IF;
END $$;

-- Read: allow authenticated users to read relevant tasks (admin, assignee, land owner/assigned)
CREATE POLICY "tasks_select_authenticated" ON public.tasks
  FOR SELECT USING (
    auth.uid() IS NOT NULL AND (
      public.is_admin() OR
      assigned_to = auth.uid() OR
      EXISTS (
        SELECT 1 FROM public.lands l
        WHERE l.id = land_id AND (l.owner_id = auth.uid() OR l.assigned_staff_id = auth.uid())
      )
    )
  );

-- Insert: admin only (clients use RPC/trigger to insert)
CREATE POLICY "tasks_insert_admin" ON public.tasks
  FOR INSERT WITH CHECK (public.is_admin());

-- Update: admin full access
CREATE POLICY "tasks_update_admin" ON public.tasks
  FOR UPDATE USING (public.is_admin()) WITH CHECK (public.is_admin());

-- Update: staff can update own assigned tasks (status / percent / proof)
CREATE POLICY "tasks_update_staff" ON public.tasks
  FOR UPDATE USING (assigned_to = auth.uid()) WITH CHECK (assigned_to = auth.uid());

-- Delete: admin only
CREATE POLICY "tasks_delete_admin" ON public.tasks
  FOR DELETE USING (public.is_admin());

-- Guard: prevent non-admin from changing restricted columns on UPDATE
CREATE OR REPLACE FUNCTION public.trg_tasks_guard_staff_updates()
RETURNS trigger AS $$
BEGIN
  IF TG_OP = 'UPDATE' AND NOT public.is_admin() THEN
    -- Allow staff to change only status, percent_done, proof_url; others must remain unchanged
    IF (NEW.land_id IS DISTINCT FROM OLD.land_id)
       OR (NEW.title IS DISTINCT FROM OLD.title)
       OR (NEW.description IS DISTINCT FROM OLD.description)
       OR (NEW.phase IS DISTINCT FROM OLD.phase)
       OR (NEW.due_date IS DISTINCT FROM OLD.due_date)
       OR (NEW.assigned_to IS DISTINCT FROM OLD.assigned_to)
       OR (COALESCE(NEW.requires_proof,false) IS DISTINCT FROM COALESCE(OLD.requires_proof,false))
    THEN
      RAISE EXCEPTION 'Not allowed to modify these fields';
    END IF;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS tasks_before_update_guard ON public.tasks;
CREATE TRIGGER tasks_before_update_guard
BEFORE UPDATE ON public.tasks
FOR EACH ROW
EXECUTE FUNCTION public.trg_tasks_guard_staff_updates();

-- Recommended indexes for tasks performance
CREATE INDEX IF NOT EXISTS idx_tasks_land ON public.tasks(land_id);
CREATE INDEX IF NOT EXISTS idx_tasks_land_phase ON public.tasks(land_id, phase);
CREATE INDEX IF NOT EXISTS idx_tasks_assigned ON public.tasks(assigned_to);
CREATE INDEX IF NOT EXISTS idx_tasks_due ON public.tasks(due_date);
CREATE INDEX IF NOT EXISTS idx_tasks_status_active ON public.tasks(status) WHERE status <> 'completed';

-- 13) Integrity, RLS, and dedup hardening (quick wins)
-- Add FK from tasks.land_id to lands(id) if not already present
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint c
    JOIN pg_class t ON t.oid = c.conrelid
    WHERE t.relname = 'tasks' AND c.conname = 'tasks_land_fk'
  ) THEN
    ALTER TABLE public.tasks
      ADD CONSTRAINT tasks_land_fk FOREIGN KEY (land_id)
      REFERENCES public.lands(id) ON DELETE CASCADE;
  END IF;
END $$;

-- Add CHECK: percent_done between 0 and 100 (nullable allowed)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c
    JOIN pg_class t ON t.oid = c.conrelid
    WHERE t.relname = 'tasks' AND c.conname = 'tasks_percent_check'
  ) THEN
    ALTER TABLE public.tasks
      ADD CONSTRAINT tasks_percent_check CHECK (
        percent_done IS NULL OR (percent_done >= 0 AND percent_done <= 100)
      );
  END IF;
END $$;

-- Add CHECK: phase within 1..4 (nullable allowed)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c
    JOIN pg_class t ON t.oid = c.conrelid
    WHERE t.relname = 'tasks' AND c.conname = 'tasks_phase_check'
  ) THEN
    ALTER TABLE public.tasks
      ADD CONSTRAINT tasks_phase_check CHECK (
        phase IS NULL OR (phase BETWEEN 1 AND 4)
      );
  END IF;
END $$;

-- Enable RLS for task_templates: auth can read; admin can write
ALTER TABLE IF EXISTS public.task_templates ENABLE ROW LEVEL SECURITY;
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='task_templates' AND policyname='tt_select_auth'
  ) THEN
    DROP POLICY "tt_select_auth" ON public.task_templates;
  END IF;
  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public' AND tablename='task_templates' AND policyname='tt_write_admin'
  ) THEN
    DROP POLICY "tt_write_admin" ON public.task_templates;
  END IF;
END $$;

CREATE POLICY "tt_select_auth" ON public.task_templates
  FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "tt_write_admin" ON public.task_templates
  FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

-- Notification dedup without IMMUTABLE expression: use a maintained column
-- 1) Add created_day column
ALTER TABLE IF EXISTS public.notifications
  ADD COLUMN IF NOT EXISTS created_day date;

-- 2) Backfill existing rows
UPDATE public.notifications
  SET created_day = timezone('UTC', created_at)::date
  WHERE created_day IS NULL;

-- 3) Maintain created_day via trigger (idempotent)
CREATE OR REPLACE FUNCTION public.trg_notifications_set_created_day()
RETURNS trigger AS $$
BEGIN
  IF NEW.created_at IS NULL THEN
    NEW.created_at := now();
  END IF;
  NEW.created_day := timezone('UTC', NEW.created_at)::date;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS notifications_before_ins_upd_set_day ON public.notifications;
CREATE TRIGGER notifications_before_ins_upd_set_day
BEFORE INSERT OR UPDATE ON public.notifications
FOR EACH ROW
EXECUTE FUNCTION public.trg_notifications_set_created_day();

-- 4) Unique index for dedup
CREATE UNIQUE INDEX IF NOT EXISTS idx_notifications_dedup
  ON public.notifications(receiver_id, title, message, created_day);

-- Optional: tighten storage policies for task-proofs to own-folder (policies above already exist)
-- Recreate insert/update policies for task-proofs to ensure own-folder restriction remains explicit
DROP POLICY IF EXISTS "Auth insert own task-proofs" ON storage.objects;
CREATE POLICY "Auth insert own task-proofs" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'task-proofs' AND split_part(name, '/', 1) = auth.uid()::text
  );

DROP POLICY IF EXISTS "Auth update own task-proofs" ON storage.objects;
CREATE POLICY "Auth update own task-proofs" ON storage.objects
  FOR UPDATE USING (
    bucket_id = 'task-proofs' AND split_part(name, '/', 1) = auth.uid()::text
  ) WITH CHECK (
    bucket_id = 'task-proofs' AND split_part(name, '/', 1) = auth.uid()::text
  );
