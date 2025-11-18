# Notification Deployment Checklist

Use this checklist to deploy the proximity notification feature.

## Pre-Deployment Checklist

- [ ] Firebase project is set up with Cloud Messaging enabled
- [ ] You have the FCM Server Key from Firebase Console
- [ ] Supabase project is running (local or production)
- [ ] You have access to Supabase CLI

## Deployment Steps

### 1. Database Setup
```bash
# Apply migrations to fix schema issues
cd c:\Users\<user>\Desktop\lori
.\supabase.exe db push
```

**Expected result:** Migrations synchronized with remote database

- [x] Migrations applied successfully

**Manual Verification (via Supabase Dashboard > SQL Editor):**
```sql
-- 1. Check that 'profiles' table exists (not 'user_profiles')
SELECT table_name FROM information_schema.tables 
WHERE table_schema = 'public' AND table_name IN ('profiles', 'user_profiles');

-- 2. Check favourite_places has latitude and longitude columns
SELECT column_name FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'favourite_places';
```

- [ ] `profiles` table exists (not `user_profiles`)
- [ ] `favourite_places` has `latitude` and `longitude` columns

### 2. Edge Function Deployment
```bash
# Deploy the notification function
supabase functions deploy send-proximity-notification --no-verify-jwt
```

**Note:** The `--no-verify-jwt` flag is required for database triggers.

- [ ] Edge Function deployed successfully

### 3. Set Environment Secrets
```bash
# Get your FCM Server Key from: 
# Firebase Console > Project Settings > Cloud Messaging > Server Key

# Set the secrets (adjust for local vs production)
supabase secrets set FCM_SERVER_KEY="YOUR_FCM_SERVER_KEY_HERE"
supabase secrets set PROJECT_URL="YOUR_SUPABASE_PROJECT_URL"
supabase secrets set SERVICE_ROLE_KEY="YOUR_SERVICE_ROLE_KEY"
```

**Where to find keys:**
- **FCM Server Key:** Firebase Console > Project Settings > Cloud Messaging
- **PROJECT_URL:** 
  - Local: `http://localhost:54321`
  - Production: `https://your-project-ref.supabase.co`
- **SERVICE_ROLE_KEY:**
  - Local: Check output of `supabase status`
  - Production: Supabase Dashboard > Settings > API

- [ ] FCM_SERVER_KEY set
- [ ] PROJECT_URL set
- [ ] SERVICE_ROLE_KEY set

### 4. Verification
```bash
# Verify secrets are set
supabase secrets list
```

Expected output should show:
- FCM_SERVER_KEY
- PROJECT_URL (or SUPABASE_URL)
- SERVICE_ROLE_KEY (or SUPABASE_SERVICE_ROLE_KEY)

- [ ] All secrets verified

### 5. Testing

#### Test 1: Check FCM Token Storage
1. Open the app and sign in
2. Check database:
   ```sql
   SELECT id, fcm_token FROM profiles LIMIT 5;
   ```
3. Verify your user has an FCM token

- [ ] FCM tokens are being saved

#### Test 2: Add Favourite Place
1. In app: Account > Favourite Places > Add Place
2. Check database:
   ```sql
   SELECT id, name, latitude, longitude FROM favourite_places;
   ```
3. Verify lat/lon are populated

- [ ] Favourite place saved with coordinates

#### Test 3: Submit Test Report
1. Submit a report near your favourite place (within 1km)
2. Check you receive a notification
3. Check logs:
   ```bash
   supabase functions logs send-proximity-notification
   ```
4. Check trigger logs:
   ```sql
   SELECT * FROM notification_trigger_logs ORDER BY created_at DESC LIMIT 5;
   ```

- [ ] Notification received
- [ ] Logs show successful execution

## Post-Deployment

### Monitor Logs Regularly
```bash
# Check Edge Function logs
supabase functions logs send-proximity-notification

# Check trigger logs
SELECT * FROM notification_trigger_logs 
WHERE created_at > NOW() - INTERVAL '1 hour'
ORDER BY created_at DESC;
```

### Common Issues

**Issue:** No notifications received
- **Check:** FCM token in database
- **Check:** Favourite places have lat/lon
- **Check:** Report is within 1km
- **Check:** Edge Function logs for errors

**Issue:** "Failed to send notification" in logs
- **Check:** FCM_SERVER_KEY is correct
- **Check:** Firebase project has Cloud Messaging enabled
- **Check:** Android app has correct `google-services.json`

**Issue:** Trigger not firing
- **Check:** Trigger exists: `SELECT * FROM pg_trigger WHERE tgname LIKE '%notification%';`
- **Check:** pgnet extension enabled: `SELECT * FROM pg_extension WHERE extname = 'http';`
- **Check:** Trigger logs table exists: `\dt notification_trigger_logs`

## Success Criteria

✅ The notification system is working when:
1. New reports automatically trigger notifications
2. Only users with favourite places within 1km receive notifications
3. Notifications appear in the app and system tray
4. Tapping a notification navigates to the report details
5. Logs show successful execution without errors

## Rollback Plan

If issues occur, you can temporarily disable notifications:

```sql
-- Disable the trigger
DROP TRIGGER IF EXISTS notify_users_on_new_report ON reports;

-- Re-enable later
CREATE TRIGGER notify_users_on_new_report
  AFTER INSERT ON reports
  FOR EACH ROW
  EXECUTE FUNCTION handle_new_report_for_notification();
```
