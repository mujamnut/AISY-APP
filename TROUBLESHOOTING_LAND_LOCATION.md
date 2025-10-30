# Troubleshooting: Land Location PostGIS Error

## Problem 1: Geometry Type Mismatch ✅ FIXED
**Error**: `Geometry type (Point) does not match column type (Polygon)`

**Solution**: Updated `land_model.dart` to create Polygon instead of Point.

---

## Problem 2: NOT NULL Constraint Violation ⚠️ CURRENT

**Error**:
```
null value in column "location" of relation "lands" violates not-null constraint
```

**Root Cause**: Database requires `location` field, but we're trying to insert without it.

**Solution**: Use RPC function `insert_land_with_location` to insert with geometry in one transaction.

---

## How to Fix (Step by Step)

### Step 1: Verify RPC Functions Exist

Open Supabase SQL Editor and run:

```sql
SELECT routine_name, routine_type
FROM information_schema.routines
WHERE routine_name IN ('update_land_location', 'insert_land_with_location')
AND routine_schema = 'public';
```

**Expected Result**:
```
routine_name              | routine_type
--------------------------+--------------
insert_land_with_location | FUNCTION
update_land_location      | FUNCTION
```

If you see **0 rows**, the functions don't exist. Continue to Step 2.

---

### Step 2: Create RPC Functions

Copy and paste this entire SQL script into Supabase SQL Editor:

```sql
-- Function to insert land with location in one transaction
CREATE OR REPLACE FUNCTION insert_land_with_location(
  p_name TEXT,
  p_owner_id UUID,
  p_location_wkt TEXT,
  p_lease_start DATE DEFAULT NULL,
  p_lease_end DATE DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  new_land_id UUID;
BEGIN
  INSERT INTO lands (name, owner_id, location, lease_start, lease_end)
  VALUES (
    p_name,
    p_owner_id,
    ST_GeomFromText(p_location_wkt, 4326),
    p_lease_start,
    p_lease_end
  )
  RETURNING id INTO new_land_id;

  RETURN new_land_id;
END;
$$;

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION insert_land_with_location(TEXT, UUID, TEXT, DATE, DATE) TO authenticated;

-- Function to update land location
CREATE OR REPLACE FUNCTION update_land_location(
  land_id UUID,
  location_wkt TEXT
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  UPDATE lands
  SET location = ST_GeomFromText(location_wkt, 4326)
  WHERE id = land_id;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION update_land_location(UUID, TEXT) TO authenticated;
```

Click **Run** (or press Ctrl+Enter).

---

### Step 3: Test the Function

Test the RPC function directly in SQL Editor:

```sql
-- Test insert with a sample polygon
SELECT insert_land_with_location(
  'Test Sawah',                                    -- p_name
  '00000000-0000-0000-0000-000000000000'::UUID,   -- p_owner_id (use real owner ID)
  'POLYGON((102.237 6.117, 102.238 6.117, 102.238 6.118, 102.237 6.118, 102.237 6.117))',  -- p_location_wkt
  NULL,                                            -- p_lease_start
  NULL                                             -- p_lease_end
);
```

**Expected Result**: Should return a UUID (the new land ID).

If you get an error, check:
- PostGIS extension is enabled: `CREATE EXTENSION IF NOT EXISTS postgis;`
- `lands` table has correct columns

---

### Step 4: Verify Data Inserted

Check if the land was created:

```sql
SELECT id, name, owner_id, ST_AsText(location) as location_wkt, created_at
FROM lands
ORDER BY created_at DESC
LIMIT 5;
```

**Expected Result**:
```
id    | name        | owner_id | location_wkt                              | created_at
------|-------------|----------|-------------------------------------------|------------------
uuid  | Test Sawah  | uuid     | POLYGON((102.237 6.117, 102.238 6.117,..))| 2025-10-25 ...
```

---

### Step 5: Clean Up Test Data

Delete the test land:

```sql
DELETE FROM lands WHERE name = 'Test Sawah';
```

---

## Alternative: Make Location Nullable (Not Recommended)

If you don't want to require location, you can make the column nullable:

```sql
ALTER TABLE lands
ALTER COLUMN location DROP NOT NULL;
```

⚠️ **Warning**: This is NOT recommended because:
- Location is essential for a field/land
- PostGIS queries won't work without geometry
- Better to enforce data quality at database level

---

## How the App Handles Errors

The Flutter app now:

1. ✅ Validates that user selected a location before allowing save
2. ✅ Creates proper Polygon WKT format from coordinates
3. ✅ Calls `insert_land_with_location` RPC function
4. ✅ Shows clear error message if RPC is missing
5. ✅ Logs errors for debugging

**Error Message in App**:
```
"Failed to create land. Please ensure Supabase migration is run."
```

If you see this, run the SQL migration from Step 2.

---

## Verification Checklist

- [ ] PostGIS extension enabled
- [ ] `insert_land_with_location` function exists
- [ ] `update_land_location` function exists
- [ ] Functions have EXECUTE permission for `authenticated` role
- [ ] Test insert works
- [ ] App can create land with location

---

## Support

If you still get errors after following all steps:

1. Check Supabase logs: Dashboard → Logs → Postgres
2. Verify table schema:
```sql
\d lands
```
3. Check PostGIS version:
```sql
SELECT PostGIS_version();
```

Should return version like `3.4.0` or higher.
