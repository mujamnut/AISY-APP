-- Example RLS policies for lands/tasks with roles: admin, staff, owner
-- Assumes a users table with role text and id matching auth.users.id

-- Enable RLS
ALTER TABLE public.lands ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.field_logs ENABLE ROW LEVEL SECURITY;

-- Helper: is admin
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.role = 'admin'
  );
$$ LANGUAGE sql STABLE;

-- lands policies
-- Admin: split per-command to avoid WITH CHECK on SELECT/DELETE
DROP POLICY IF EXISTS lands_admin_select ON public.lands;
CREATE POLICY lands_admin_select ON public.lands
  FOR SELECT USING (public.is_admin());

DROP POLICY IF EXISTS lands_admin_insert ON public.lands;
CREATE POLICY lands_admin_insert ON public.lands
  FOR INSERT WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS lands_admin_update ON public.lands;
CREATE POLICY lands_admin_update ON public.lands
  FOR UPDATE USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS lands_admin_delete ON public.lands;
CREATE POLICY lands_admin_delete ON public.lands
  FOR DELETE USING (public.is_admin());

DROP POLICY IF EXISTS lands_owner_select ON public.lands;
CREATE POLICY lands_owner_select ON public.lands
  FOR SELECT USING (owner_id = auth.uid());

-- tasks policies: admin full, owner select where task.land_id belongs to owner, staff select/modify where assigned
DROP POLICY IF EXISTS tasks_admin_select ON public.tasks;
CREATE POLICY tasks_admin_select ON public.tasks
  FOR SELECT USING (public.is_admin());

DROP POLICY IF EXISTS tasks_admin_insert ON public.tasks;
CREATE POLICY tasks_admin_insert ON public.tasks
  FOR INSERT WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS tasks_admin_update ON public.tasks;
CREATE POLICY tasks_admin_update ON public.tasks
  FOR UPDATE USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS tasks_admin_delete ON public.tasks;
CREATE POLICY tasks_admin_delete ON public.tasks
  FOR DELETE USING (public.is_admin());

DROP POLICY IF EXISTS tasks_owner_select ON public.tasks;
CREATE POLICY tasks_owner_select ON public.tasks
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.lands l WHERE l.id = land_id AND l.owner_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS tasks_staff_select ON public.tasks;
CREATE POLICY tasks_staff_select ON public.tasks
  FOR SELECT USING (assigned_to = auth.uid());

DROP POLICY IF EXISTS tasks_staff_insert ON public.tasks;
CREATE POLICY tasks_staff_insert ON public.tasks
  FOR INSERT WITH CHECK (assigned_to = auth.uid());

DROP POLICY IF EXISTS tasks_staff_update ON public.tasks;
CREATE POLICY tasks_staff_update ON public.tasks
  FOR UPDATE USING (assigned_to = auth.uid()) WITH CHECK (assigned_to = auth.uid());

-- field_logs policies
DROP POLICY IF EXISTS field_logs_admin_select ON public.field_logs;
CREATE POLICY field_logs_admin_select ON public.field_logs
  FOR SELECT USING (public.is_admin());

DROP POLICY IF EXISTS field_logs_admin_insert ON public.field_logs;
CREATE POLICY field_logs_admin_insert ON public.field_logs
  FOR INSERT WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS field_logs_admin_update ON public.field_logs;
CREATE POLICY field_logs_admin_update ON public.field_logs
  FOR UPDATE USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS field_logs_admin_delete ON public.field_logs;
CREATE POLICY field_logs_admin_delete ON public.field_logs
  FOR DELETE USING (public.is_admin());

-- owner can SELECT logs for lands they own
DROP POLICY IF EXISTS field_logs_owner_select ON public.field_logs;
CREATE POLICY field_logs_owner_select ON public.field_logs
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.lands l WHERE l.id = land_id AND l.owner_id = auth.uid()
    )
  );

-- staff can manage own logs
DROP POLICY IF EXISTS field_logs_staff_select ON public.field_logs;
CREATE POLICY field_logs_staff_select ON public.field_logs
  FOR SELECT USING (staff_user_id = auth.uid());

DROP POLICY IF EXISTS field_logs_staff_insert ON public.field_logs;
CREATE POLICY field_logs_staff_insert ON public.field_logs
  FOR INSERT WITH CHECK (staff_user_id = auth.uid());

DROP POLICY IF EXISTS field_logs_staff_update ON public.field_logs;
CREATE POLICY field_logs_staff_update ON public.field_logs
  FOR UPDATE USING (staff_user_id = auth.uid()) WITH CHECK (staff_user_id = auth.uid());
