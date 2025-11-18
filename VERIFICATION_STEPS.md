# Complete Notification Verification Checklist

Follow these steps IN ORDER to verify and test notifications.

## Part 1: Database Schema Verification (Supabase Dashboard)

### 1.1 Open Supabase Dashboard
1. Go to: https://supabase.com/dashboard/project/your-project-ref
2. Navigate to: **SQL Editor** (left sidebar)
3. Click: **New Query**

### 1.2 Check Profiles Table
Paste and run:
```sql
SELECT table_name
FROM information_schema.tables 
WHERE table_schema = 'public' 
AND table_name IN ('profiles', 'user_profiles');
```

**Expected Result:** Should show `profiles` (NOT `user_profiles`)

- [ ] ✓ Result shows `profiles`

**If it shows `user_profiles`:** Run this fix:
```sql
-- Rename the table
ALTER TABLE public.user_profiles RENAME TO profiles;

-- Update trigger
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id)
  VALUES (new.id)
  ON CONFLICT (id) DO NOTHING;
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
```

### 1.3 Check Favourite Places Columns
Paste and run:
```sql
SELECT column_name, data_type 
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'favourite_places'
ORDER BY ordinal_position;
```

**Expected Result:** Should include columns:
- `id`
- `user_id`
- `name`
- `address`
- `location` (geometry or text)
- `latitude` (double precision)
- `longitude` (double precision)
- `created_at`

- [ ] ✓ `latitude` column exists
- [ ] ✓ `longitude` column exists

**If latitude/longitude are missing:** Run this fix:
```sql
ALTER TABLE favourite_places 
ADD COLUMN IF NOT EXISTS latitude double precision,
ADD COLUMN IF NOT EXISTS longitude double precision;

-- Extract from existing location data (location is geography type)
UPDATE favourite_places
SET latitude = ST_Y(location::geometry),
    longitude = ST_X(location::geometry)
WHERE location IS NOT NULL;
```

### 1.4 Check Trigger Exists
Paste and run:
```sql
SELECT tgname, tgenabled 
FROM pg_trigger 
WHERE tgrelid = 'reports'::regclass
AND tgname LIKE '%notification%';
```

**Expected Result:** Should show at least one trigger with `tgenabled = 'O'`

- [ ] ✓ Trigger exists and is enabled

### 1.5 Check Trigger Logs Table
Paste and run:
```sql
SELECT COUNT(*) as log_count 
FROM notification_trigger_logs;
```

**Expected Result:** Should return a number (even 0 is fine, just needs to exist)

- [ ] ✓ Table exists (no error)

---

## Part 2: App Verification (Flutter App)

### 2.1 Check FCM Token is Saved

**In Supabase Dashboard > Table Editor:**
1. Click **Table Editor** in left sidebar
2. Select `profiles` table
3. Find your user row (by email or id)
4. Check the `fcm_token` column

- [ ] ✓ Your user has a non-null `fcm_token` value

**If fcm_token is NULL:**
1. Force close the Lori app completely
2. Reopen the app
3. Wait 10 seconds for initialization
4. Check the database again

### 2.2 Add a Favourite Place

**In the Lori app:**
1. Go to: **Account** tab (bottom navigation)
2. Scroll down to: **Favourite Places**
3. Tap: **Add Favourite Place**
4. Search for a location (e.g., your home address)
5. Select the location from search results
6. Tap: **Save**

- [ ] ✓ Favourite place added successfully

**Verify in database (Table Editor > favourite_places):**
```sql
SELECT id, name, latitude, longitude, user_id
FROM favourite_places
ORDER BY created_at DESC
LIMIT 5;
```

Check:
- [ ] ✓ Your favourite place appears in the table
- [ ] ✓ `latitude` is not null
- [ ] ✓ `longitude` is not null

---

## Part 3: Test Notification (Critical!)

### 3.1 Prepare for Test

**Important:** Before submitting a test report, note:
1. Your favourite place coordinates (from database above)
2. You'll need to be within ~1km of that location

**Calculate if you're in range:**
Use this tool or manual calculation:
- If your favourite place is at: `latitude=X, longitude=Y`
- Your current location needs to be within ~1km radius

### 3.2 Submit Test Report

**In the Lori app:**
1. Go to: **Map** tab
2. Make sure your current location is shown on map
3. **Move the map** so the pin is within 1km of your favourite place
   - OR physically go near your favourite place
4. Tap: **Report** button
5. Fill out the suspicious activity report
6. Tap: **Submit**

- [ ] ✓ Report submitted successfully

### 3.3 Check for Notification (wait 5-10 seconds)

Look for:
- [ ] ✓ Push notification appeared (banner or lock screen)
- [ ] ✓ Notification sound/vibration occurred

**If no notification appeared after 30 seconds, proceed to troubleshooting below.**

---

## Part 4: Troubleshooting & Logs

### 4.1 Check Trigger Logs (SQL Editor)
```sql
SELECT 
  created_at,
  log_message,
  metadata
FROM notification_trigger_logs 
ORDER BY created_at DESC 
LIMIT 10;
```

**Look for:**
- "Trigger started for new report"
- "Successfully called http_post"

- [ ] ✓ Logs show trigger fired
- [ ] ✓ No error messages

**If you see errors:**
- Copy the error message
- Check if it mentions missing tables or columns

### 4.2 Check Edge Function Logs

**Open PowerShell in project directory:**
```powershell
cd c:\Users\<user>\Desktop\lori
.\supabase.exe functions logs send-proximity-notification --limit 20
```

**Look for (most recent entries):**
- "Processing new report ID: [your-report-id]"
- "Report [id] is within 1km of place [place-id]"
- "FCM token found for user [user-id]. Sending notification."
- "Successfully sent notification to user [user-id]"

- [ ] ✓ Logs show function executed
- [ ] ✓ Distance calculated and within range
- [ ] ✓ FCM notification sent successfully

**Common errors and fixes:**

| Error | Fix |
|-------|-----|
| "No favourite places found" | Add a favourite place in the app |
| "No FCM token found" | Restart app, check profiles table |
| "Failed to send notification" | Check FCM_SERVER_KEY is correct |
| "User not in profiles table" | Manually insert: `INSERT INTO profiles (id) VALUES ('your-user-id')` |

### 4.3 Check Report Was Created

**In Table Editor > reports:**
```sql
SELECT id, incident_location, created_at
FROM reports
ORDER BY created_at DESC
LIMIT 5;
```

- [ ] ✓ Your test report appears
- [ ] ✓ `incident_location` is not null

### 4.4 Manual Distance Check

**Calculate actual distance:**
```sql
-- Replace with your actual coordinates:
-- report_lat = your report latitude
-- report_lon = your report longitude  
-- place_lat = your favourite place latitude
-- place_lon = your favourite place longitude

SELECT 
  fp.name,
  fp.latitude as place_lat,
  fp.longitude as place_lon,
  6371 * acos(
    cos(radians(YOUR_REPORT_LAT)) * cos(radians(fp.latitude)) * 
    cos(radians(fp.longitude) - radians(YOUR_REPORT_LON)) + 
    sin(radians(YOUR_REPORT_LAT)) * sin(radians(fp.latitude))
  ) AS distance_km
FROM favourite_places fp;
```

- [ ] ✓ Distance is ≤ 1.0 km

---

## Quick Reference: Project URLs

- **Supabase Dashboard:** https://supabase.com/dashboard/project/your-project-ref
- **Edge Functions:** https://supabase.com/dashboard/project/your-project-ref/functions
- **Table Editor:** https://supabase.com/dashboard/project/your-project-ref/editor
- **SQL Editor:** https://supabase.com/dashboard/project/your-project-ref/sql

## Commands Reference

```powershell
# Check Edge Function logs
.\supabase.exe functions logs send-proximity-notification

# List environment secrets
.\supabase.exe secrets list

# Check migration status
.\supabase.exe migration list
```

---

## Expected Final State

✅ **All checks passing:**
- [x] `profiles` table exists
- [x] `favourite_places` has `latitude` and `longitude`
- [x] Your user has an `fcm_token`
- [x] At least one favourite place saved with coordinates
- [x] Test report submitted within 1km
- [x] Push notification received
- [x] Trigger logs show success
- [x] Edge Function logs show success

🎉 **If all above are checked, notifications are fully working!**
