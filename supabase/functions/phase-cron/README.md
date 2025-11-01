# phase-cron (Edge Function)

Runs every hour (or your chosen schedule) to recalculate `lands.progress_percent` and auto‑advance phases by calling the database RPC `recalc_and_advance_all()`.

## Deploy

1) Set secrets (service role is required):

```
supabase secrets set \
  SUPABASE_URL=<your-project-url> \
  SUPABASE_SERVICE_ROLE_KEY=<your-service-role-key>
```

2) Deploy the function (no JWT verification required for scheduler):

```
supabase functions deploy phase-cron --no-verify-jwt
```

3) Create a schedule (hourly):

```
supabase functions schedule create phase-cron --cron "0 * * * *"
```

To change frequency, update the cron expression and re-run the schedule create/update command.

## What it does

- Calls `public.recalc_and_advance_all()` which internally:
  - Loops through all `lands`
  - Calls `recalc_land_progress(land_id)`
  - Calls `auto_advance_phase(land_id)`

## Notes

- Keep database triggers enabled for real‑time behavior. This scheduled function acts as a self‑healing safety net.
- The function requires `SUPABASE_SERVICE_ROLE_KEY` because it touches all rows.

