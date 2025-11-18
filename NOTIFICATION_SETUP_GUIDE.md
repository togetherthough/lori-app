# Proximity Notification Setup Guide

This guide explains how to complete the setup of proximity notifications for the Lori app.

## Overview

The proximity notification system works as follows:
1. User adds a "favourite place" (e.g., their home) in the app
2. When a suspicious activity/emergency report is posted within 1km of any user's favourite place
3. A database trigger fires and calls an Edge Function
4. The Edge Function sends a push notification via Firebase Cloud Messaging (FCM) to affected users

## Prerequisites

- Supabase project with local development environment or production instance
- Firebase project with Cloud Messaging enabled
- FCM Server Key from Firebase Console

## Setup Steps

### 1. Apply Database Migrations

Run the following migrations in order:

```bash
# Navigate to your project directory
cd c:\Users\<user>\Desktop\lori

# Apply the migrations (if using local Supabase)
supabase db push
```

The following migrations fix critical schema issues:
- `20250713140000_rename_user_profiles_to_profiles.sql` - Renames user_profiles table to match app expectations
- `20250713140100_add_lat_lon_to_favourite_places.sql` - Adds latitude/longitude columns for distance calculations

### 2. Deploy the Edge Function

Deploy the proximity notification Edge Function with the `--no-verify-jwt` flag (required for database trigger invocation):

```bash
supabase functions deploy send-proximity-notification --no-verify-jwt
```

### 3. Set Required Environment Secrets

The Edge Function requires the following secrets to be configured in Supabase:

#### Get your FCM Server Key:
1. Go to Firebase Console: https://console.firebase.google.com
2. Select your project
3. Go to Project Settings > Cloud Messaging
4. Copy the "Server key" (starts with "AAAA...")

#### Set the secrets in Supabase:

```bash
# For local development
supabase secrets set PROJECT_URL="http://localhost:54321"
supabase secrets set SERVICE_ROLE_KEY="your-local-service-role-key"
supabase secrets set FCM_SERVER_KEY="your-firebase-server-key"

# For production (use your actual Supabase project URL)
supabase secrets set PROJECT_URL="https://your-project-ref.supabase.co" --project-ref your-project-ref
supabase secrets set SERVICE_ROLE_KEY="your-service-role-key" --project-ref your-project-ref
supabase secrets set FCM_SERVER_KEY="your-firebase-server-key" --project-ref your-project-ref
```

**Note:** Your service role key can be found in:
- Local: Check `.supabase/config.toml` after running `supabase start`
- Production: Supabase Dashboard > Settings > API > service_role key

### 4. Verify the Database Trigger

Ensure the trigger is properly configured:

```sql
-- Check if trigger exists
SELECT * FROM pg_trigger WHERE tgname = 'notify_users_on_new_report';

-- Check trigger function
SELECT * FROM pg_proc WHERE proname = 'handle_new_report_for_notification';
```

If the trigger is missing, it should have been created by migration `20250713120933_add_logging_to_trigger_again.sql`.

### 5. Test the Notification Flow

#### A. Add a Favourite Place
1. Open the app and sign in
2. Go to Account > Favourite Places
3. Add a favourite place (e.g., your home address)

#### B. Submit a Test Report
1. Go to the map view
2. Submit a suspicious activity report within 1km of your favourite place
3. You should receive a push notification

#### C. Check Logs
Monitor the Edge Function logs:

```bash
# Local
supabase functions logs send-proximity-notification

# Production
supabase functions logs send-proximity-notification --project-ref your-project-ref
```

Check database trigger logs:

```sql
SELECT * FROM public.notification_trigger_logs ORDER BY created_at DESC LIMIT 10;
```

## Troubleshooting

### No Notification Received

1. **Check FCM token is saved:**
   ```sql
   SELECT id, fcm_token FROM profiles WHERE id = 'your-user-id';
   ```

2. **Check favourite places exist:**
   ```sql
   SELECT * FROM favourite_places WHERE user_id = 'your-user-id';
   ```

3. **Check trigger logs:**
   ```sql
   SELECT * FROM notification_trigger_logs ORDER BY created_at DESC;
   ```

4. **Check Edge Function logs:**
   ```bash
   supabase functions logs send-proximity-notification
   ```

5. **Verify secrets are set:**
   ```bash
   supabase secrets list
   ```

### Permission Issues

If you see permission errors in logs:

```sql
-- Grant pgnet permissions (should be in migration already)
GRANT USAGE ON SCHEMA net TO postgres, anon, authenticated, service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA net TO postgres, anon, authenticated, service_role;
```

### Distance Calculation Not Working

If notifications are not sent for reports within 1km:

1. Verify latitude/longitude are populated:
   ```sql
   SELECT id, name, latitude, longitude FROM favourite_places;
   ```

2. Test the distance calculation manually:
   ```sql
   -- Example: Calculate distance from a report location to favourite places
   SELECT 
     fp.name,
     6371 * acos(
       cos(radians(51.5074)) * cos(radians(fp.latitude)) * 
       cos(radians(fp.longitude) - radians(-0.1278)) + 
       sin(radians(51.5074)) * sin(radians(fp.latitude))
     ) AS distance_km
   FROM favourite_places fp;
   ```

## Security Considerations

- The Edge Function is deployed with `--no-verify-jwt` because it's invoked by a database trigger using the service_role key
- Keep your `FCM_SERVER_KEY` and `SERVICE_ROLE_KEY` confidential
- Row Level Security (RLS) is enabled on the `profiles` table to protect user data
- The Edge Function uses the service role key to bypass RLS for necessary queries

## Current Status

✅ **Completed:**
- Database schema with FCM tokens
- Favourite places table with coordinates
- Database trigger on new reports
- Edge Function with distance calculation
- FCM notification sending
- Flutter app with notification handling
- Local notification display
- Background message handling

✅ **Fixed in this update:**
- Table name mismatch (user_profiles → profiles)
- Missing latitude/longitude columns in favourite_places
- Coordinate extraction from PostGIS location

⚠️ **Requires manual setup:**
- Apply database migrations
- Deploy Edge Function
- Set environment secrets (FCM_SERVER_KEY, etc.)
- Test notification flow
