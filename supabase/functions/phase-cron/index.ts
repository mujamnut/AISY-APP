// Edge Function: phase-cron
// Schedules: call RPC recalc_and_advance_all to recalc progress and auto-advance phases
// Deploy: supabase functions deploy phase-cron --no-verify-jwt
// Schedule: supabase functions schedule create phase-cron --cron "0 * * * *"

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL");
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

if (!SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY) {
  console.error("Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY env vars");
}

const supabase = createClient(SUPABASE_URL ?? "", SUPABASE_SERVICE_ROLE_KEY ?? "", {
  auth: { persistSession: false },
});

serve(async (_req: Request): Promise<Response> => {
  const started = Date.now();
  try {
    const { data, error } = await supabase.rpc("recalc_and_advance_all");
    if (error) throw error;

    // Alerts: progress below threshold after Y days, or SLA exceeded
    // Try DB-based config (cron_config), fallback to env defaults
    let PROGRESS_MIN = 20,
      PROGRESS_DAYS = 14,
      LOAD_ALERT_THRESHOLD = 10,
      DUE_REMINDER_HOURS: number[] = [24, 4],
      NUDGE_DAYS = 3,
      MIN_PROGRESS_NUDGE = 10;

    try {
      const { data: cfg } = await supabase.from('cron_config').select('*').eq('id', 1).maybeSingle();
      if (cfg) {
        PROGRESS_MIN = Number(cfg.progress_alert_min ?? PROGRESS_MIN);
        PROGRESS_DAYS = Number(cfg.progress_alert_days ?? PROGRESS_DAYS);
        LOAD_ALERT_THRESHOLD = Number(cfg.load_alert_threshold ?? LOAD_ALERT_THRESHOLD);
        if (cfg.due_reminder_hours) {
          DUE_REMINDER_HOURS = String(cfg.due_reminder_hours)
            .split(',')
            .map((s: string) => Number(s.trim()))
            .filter((n: number) => !Number.isNaN(n));
        }
        NUDGE_DAYS = Number(cfg.nudge_days ?? NUDGE_DAYS);
        MIN_PROGRESS_NUDGE = Number(cfg.min_progress_nudge ?? MIN_PROGRESS_NUDGE);
      } else {
        // Fallback to env
        PROGRESS_MIN = Number(Deno.env.get("PROGRESS_ALERT_MIN") ?? PROGRESS_MIN);
        PROGRESS_DAYS = Number(Deno.env.get("PROGRESS_ALERT_DAYS") ?? PROGRESS_DAYS);
        LOAD_ALERT_THRESHOLD = Number(Deno.env.get("LOAD_ALERT_THRESHOLD") ?? LOAD_ALERT_THRESHOLD);
        DUE_REMINDER_HOURS = (Deno.env.get("DUE_REMINDER_HOURS") ?? DUE_REMINDER_HOURS.join(','))
          .split(',')
          .map((s) => Number(s.trim()))
          .filter((n) => !Number.isNaN(n));
        NUDGE_DAYS = Number(Deno.env.get("NUDGE_DAYS") ?? NUDGE_DAYS);
        MIN_PROGRESS_NUDGE = Number(Deno.env.get("MIN_PROGRESS_NUDGE") ?? MIN_PROGRESS_NUDGE);
      }
    } catch (_) {
      // Env fallback
      PROGRESS_MIN = Number(Deno.env.get("PROGRESS_ALERT_MIN") ?? PROGRESS_MIN);
      PROGRESS_DAYS = Number(Deno.env.get("PROGRESS_ALERT_DAYS") ?? PROGRESS_DAYS);
      LOAD_ALERT_THRESHOLD = Number(Deno.env.get("LOAD_ALERT_THRESHOLD") ?? LOAD_ALERT_THRESHOLD);
      DUE_REMINDER_HOURS = (Deno.env.get("DUE_REMINDER_HOURS") ?? DUE_REMINDER_HOURS.join(','))
        .split(',')
        .map((s) => Number(s.trim()))
        .filter((n) => !Number.isNaN(n));
      NUDGE_DAYS = Number(Deno.env.get("NUDGE_DAYS") ?? NUDGE_DAYS);
      MIN_PROGRESS_NUDGE = Number(Deno.env.get("MIN_PROGRESS_NUDGE") ?? MIN_PROGRESS_NUDGE);
    }

    // Fetch lands with owner
    const { data: lands } = await supabase.from("lands").select("id, owner_id, start_date, current_phase, last_phase_update, progress_percent");
    const { data: phases } = await supabase.from("phase_config").select("phase, label, sla_days").eq("active", true);

    const phaseMap = new Map<string, number>();
    (phases ?? []).forEach((p: any) => phaseMap.set((p.label as string).toLowerCase(), p.sla_days ?? null));

    const now = new Date();
    const notifications: any[] = [];

    for (const land of lands ?? []) {
      const start = land.start_date ? new Date(land.start_date) : null;
      const sinceStartDays = start ? Math.floor((now.getTime() - start.getTime()) / 86400000) : null;
      if (sinceStartDays !== null && sinceStartDays >= PROGRESS_DAYS && (land.progress_percent ?? 0) < PROGRESS_MIN && land.owner_id) {
        notifications.push({ receiver_id: land.owner_id, title: "Kemajuan Rendah", message: `Progress ${Math.round(land.progress_percent ?? 0)}% selepas ${sinceStartDays} hari`, type: "warning", created_at: new Date().toISOString() });
      }

      const cur = (land.current_phase ?? "").toLowerCase();
      const sla = phaseMap.get(cur);
      if (sla && land.last_phase_update) {
        const last = new Date(land.last_phase_update);
        const days = Math.floor((now.getTime() - last.getTime()) / 86400000);
        if (days > sla && land.owner_id) {
          notifications.push({ receiver_id: land.owner_id, title: "SLA Fasa Melepasi", message: `Fasa ${cur} melebihi sasaran ${sla} hari (+${days - sla})`, type: "warning", created_at: new Date().toISOString() });
        }
      }
    }

    // Load balancing alert: tasks due next 7 days per staff
    const next7 = new Date(Date.now() + 7 * 86400000).toISOString();
    const nowIso = new Date().toISOString();
    const { data: dueTasks } = await supabase
      .from("tasks")
      .select("assigned_to, count:id")
      .gte("due_date", nowIso)
      .lt("due_date", next7)
      .neq("status", "completed")
      .not("assigned_to", "is", null)
      .group("assigned_to");

    for (const row of dueTasks ?? []) {
      if ((row.count ?? 0) > LOAD_ALERT_THRESHOLD && row.assigned_to) {
        notifications.push({ receiver_id: row.assigned_to, title: "Beban Tugasan Tinggi", message: `Anda mempunyai ${row.count} tugasan due 7 hari ini`, type: "info", created_at: new Date().toISOString() });
      }
    }

    // Accumulate all notifications; inserted once at the end

    // Due reminders (24h/4h before due)
    for (const hrs of DUE_REMINDER_HOURS) {
      const start = new Date(now.getTime());
      const end = new Date(now.getTime() + hrs * 3600_000);
      const { data: dueSoon } = await supabase
        .from("tasks")
        .select("id,title,due_date,assigned_to")
        .gte("due_date", start.toISOString())
        .lt("due_date", end.toISOString())
        .neq("status", "completed");
      for (const t of dueSoon ?? []) {
        if (t.assigned_to) {
          notifications.push({
            receiver_id: t.assigned_to,
            title: "Tugasan Hampir Due",
            message: `${t.title ?? 'Tugasan'} akan due dalam ${hrs} jam`,
            type: "info",
            created_at: new Date().toISOString(),
          });
        }
      }
    }

    // Nudge: in_progress or pending, low percent, stale updated_at
    const { data: nudgeTasks } = await supabase
      .from("tasks")
      .select("id,title,assigned_to,updated_at,percent_done,status")
      .in("status", ["pending", "in_progress"]);
    for (const t of nudgeTasks ?? []) {
      const upd = t.updated_at ? new Date(t.updated_at) : null;
      const ageDays = upd ? (now.getTime() - upd.getTime()) / 86400000 : 999;
      const pct = typeof t.percent_done === 'number' ? t.percent_done : Number(t.percent_done ?? 0);
      if (ageDays >= NUDGE_DAYS && pct < MIN_PROGRESS_NUDGE && t.assigned_to) {
        notifications.push({
          receiver_id: t.assigned_to,
          title: "Ingatkan Kemajuan",
          message: `${t.title ?? 'Tugasan'} belum bergerak ${Math.floor(ageDays)} hari`,
          type: "warning",
          created_at: new Date().toISOString(),
        });
      }
    }

    if (notifications.length > 0) {
      await supabase.from("notifications").insert(notifications);
    }

    const tookMs = Date.now() - started;
    return new Response(
      JSON.stringify({ ok: true, data, tookMs, alerts: notifications.length }),
      { headers: { "Content-Type": "application/json" }, status: 200 },
    );
  } catch (e) {
    const tookMs = Date.now() - started;
    return new Response(
      JSON.stringify({ ok: false, error: String(e), tookMs }),
      { headers: { "Content-Type": "application/json" }, status: 500 },
    );
  }
});
