# Notification System Testing Guide

## ✅ Deployment Complete!

The following have been successfully deployed:
- ✅ Database migrations synchronized
- ✅ Edge Function deployed (`send-proximity-notification`)
- ✅ All environment secrets configured

## Important: Manual Schema Verification Required

Before testing, verify the database schema in your Supabase Dashboard:

### Go to: Supabase Dashboard > SQL Editor

Run these queries to verify the schema fixes were applied:

```sql
-- 1. Check that 'profiles' table exists (should return 'profiles')
SELECT table_name FROM information_schema.tables 
WHERE table_schema = 'public' AND table_name IN ('profiles', 'user_profiles');

-- 2. Check favourite_places columns (should include latitude and longitude)
SELECT column_name, data_type 
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'favourite_places'
ORDER BY ordinal_position;

-- 3. Verify profiles table has fcm_token column
SELECT column_name, data_type 
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'profiles';
```

### If `user_profiles` still exists instead of `profiles`:

The migration didn't apply correctly. Manually rename it:

```sql
-- Backup first!
CREATE TABLE profiles AS TABLE user_profiles WITH DATA;
DROP TABLE user_profiles CASCADE;

-- Recreate constraints
ALTER TABLE profiles ADD PRIMARY KEY (id);
ALTER TABLE profiles ADD CONSTRAINT profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Users can view and update their own profile" ON profiles FOR ALL USING (auth.uid() = id) WITH CHECK (auth.uid() = id);
```

### If `latitude` and `longitude` columns are missing from `favourite_places`:

```sql
ALTER TABLE favourite_places 
ADD COLUMN IF NOT EXISTS latitude double precision,
ADD COLUMN IF NOT EXISTS longitude double precision;

-- Extract from existing location data
UPDATE favourite_places
SET latitude = ST_Y(ST_GeomFromText(location)),
    longitude = ST_X(ST_GeomFromText(location))
WHERE location IS NOT NULL;
```

## Testing the Notification Flow

### Test 1: Verify FCM Token Storage

1. **Open the app and sign in**
2. **Check the database** (Supabase Dashboard > Table Editor > profiles):
   - Find your user record
   - Verify the `fcm_token` column has a value (long string starting with letters/numbers)
   - ❌ If `fcm_token` is NULL:
     - Force close and reopen the app
     - Check app logs for FCM initialization errors

### Test 2: Add a Favourite Place

1. **In the app:**
   - Go to Account > Favourite Places
   - Tap "Add Favourite Place"
   - Search for and select a location (e.g., your home)
   - Save the place

2. **Verify in database** (Table Editor > favourite_places):
   ```sql
   SELECT id, name, latitude, longitude FROM favourite_places;
   ```
   - Your place should appear with populated `latitude` and `longitude` values
   - ❌ If lat/lon are NULL, the trigger didn't fire - check the migration was applied

### Test 3: Submit a Test Report Near Your Favourite Place

1. **In the app:**
   - Go to the Map view
   - **Important:** Move to a location within 1km of your favourite place
   - Submit a new suspicious activity report

2. **Expected:** You should receive a push notification within a few seconds

3. **Check Edge Function logs:**
   ```bash
   cd c:\Users\<user>\Desktop\lori
   .\supabase.exe functions logs send-proximity-notification
   ```
   
   Look for:
   - "Processing new report ID: [report-id]"
   - "Report [id] is within 1km of place [place-id]"
   - "FCM token found for user [user-id]. Sending notification."
   - "Successfully sent notification to user [user-id]"

4. **Check database trigger logs:**
   ```sql
   SELECT * FROM notification_trigger_logs 
   ORDER BY created_at DESC 
   LIMIT 10;
   ```
   
   Should show:
   - "Trigger started for new report"
   - "Successfully called http_post"

### Test 4: Verify Notification Appears in App

1. **Tap the notification** (system tray or lock screen)
2. **Expected:** App opens and navigates to the report details
3. **In app:** Go to Account > Notification History
4. **Expected:** Your notification appears in the list

## Troubleshooting

### ❌ No Notification Received

**Check 1: FCM Token**
```sql
SELECT id, fcm_token FROM profiles WHERE id = 'your-user-id';
```
- If NULL → App FCM initialization failed
- Check Android notification permissions are granted

**Check 2: Favourite Place Within Range**
```sql
-- Replace with your report's location and favourite place coordinates
SELECT 
  6371 * acos(
    cos(radians(51.5074)) * cos(radians(fp.latitude)) * 
    cos(radians(fp.longitude) - radians(-0.1278)) + 
    sin(radians(51.5074)) * sin(radians(fp.latitude))
  ) AS distance_km
FROM favourite_places fp
WHERE user_id = 'your-user-id';
```
- Distance should be ≤ 1.0 km

**Check 3: Trigger Fired**
```sql
SELECT * FROM notification_trigger_logs 
WHERE created_at > NOW() - INTERVAL '10 minutes'
ORDER BY created_at DESC;
```

**Check 4: Edge Function Errors**
```bash
.\supabase.exe functions logs send-proximity-notification --limit 50
```

**Check 5: FCM Server Key Valid**
- Go to Firebase Console > Project Settings > Cloud Messaging
- Verify the Server Key matches what's in Supabase secrets
- Try regenerating and updating if needed:
  ```bash
  .\supabase.exe secrets set FCM_SERVER_KEY="new-key-here"
  ```

### ❌ Trigger Not Firing

```sql
-- Check if trigger exists
SELECT tgname, tgtype, tgenabled 
FROM pg_trigger 
WHERE tgname LIKE '%notification%';

-- Check if function exists
SELECT proname, prosrc 
FROM pg_proc 
WHERE proname = 'handle_new_report_for_notification';
```

If missing, the migration wasn't applied. Reapply manually or check migration history.

### ❌ Edge Function Returns Error

Common errors:

1. **"User not found in profiles table"**
   - Create profile record:
     ```sql
     INSERT INTO profiles (id) VALUES ('user-id-here');
     ```

2. **"Failed to send FCM notification"**
   - Invalid FCM_SERVER_KEY
   - Token expired (user needs to reopen app to refresh)
   - Firebase Cloud Messaging not enabled in Firebase Console

3. **"No favourite places found"**
   - User hasn't added any favourite places
   - favourite_places table is empty

## Success Checklist

- [ ] `profiles` table exists (not `user_profiles`)
- [ ] `favourite_places` has `latitude` and `longitude` columns
- [ ] Your user has an `fcm_token` in the database
- [ ] You've added at least one favourite place
- [ ] Favourite place has valid lat/lon coordinates
- [ ] You submitted a report within 1km of your favourite place
- [ ] You received a push notification
- [ ] Tapping notification navigates to report details
- [ ] Notification appears in app's notification history
- [ ] Edge Function logs show successful execution
- [ ] Database trigger logs show no errors

## Next Steps

Once notifications are working:

1. **Test with multiple users** - Have someone else add a favourite place and submit a report nearby
2. **Test edge cases:**
   - Report exactly at 1km boundary
   - Multiple favourite places for one user
   - Multiple users near the same report
3. **Monitor performance** - Check Edge Function execution time in logs
4. **Set up alerts** - Monitor failed notification delivery rates

## Support

If issues persist:
- Check Supabase Edge Function logs: `.\supabase.exe functions logs send-proximity-notification`
- Check database trigger logs: `SELECT * FROM notification_trigger_logs`
- Review the `NOTIFICATION_SETUP_GUIDE.md` for detailed architecture explanation
- Verify all environment secrets are correctly set: `.\supabase.exe secrets list`
