# 📍 Proximity Notification System - Implementation Guide

This document details the complete implementation of the proximity notification feature in the Lori app.

---

## 📋 Table of Contents

1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Components](#components)
4. [Setup Process](#setup-process)
5. [Fixes & Solutions](#fixes--solutions)
6. [Testing](#testing)
7. [Troubleshooting](#troubleshooting)

---

## Overview

The proximity notification system sends push notifications to users when a new report is created within 50km of their favorite places.

### How It Works:

1. User creates a report with a location
2. Report is inserted into the `reports` table
3. Database trigger fires and calls the Edge Function
4. Edge Function calculates distances to all users' favorite places
5. For users with favorite places within 50km, FCM notifications are sent
6. User receives push notification on their device

---

## Architecture

```
┌─────────────────┐
│  Mobile App     │ (Creates Report)
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│ Supabase DB     │ (Insert into reports table)
└────────┬────────┘
         │
         ▼ (Database Trigger)
┌─────────────────┐
│  Edge Function  │ (Calculate distances, fetch FCM tokens)
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Firebase FCM   │ (Send push notification)
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Mobile App     │ (Display notification)
└─────────────────┘
```

---

## Components

### 1. Database Schema

**Tables:**
- `reports` - Stores incident reports with `incident_location` (PostGIS geography)
- `favourite_places` - Stores user's favorite places with lat/long coordinates
- `profiles` - Stores user FCM tokens
- `notification_trigger_logs` - Logs trigger execution for debugging

**Key Columns:**
```sql
reports.incident_location    -- geography (POINT)
favourite_places.latitude    -- numeric
favourite_places.longitude   -- numeric
profiles.fcm_token           -- text (Firebase Cloud Messaging token)
```

### 2. Database Trigger

**File:** Migration `20250713120933_add_logging_to_trigger_again.sql`

**Trigger Function:** `handle_new_report_for_notification()`

**What it does:**
- Fires on INSERT to `reports` table
- Converts `incident_location` from binary geography to WKT text format
- Sends HTTP POST to Edge Function with report data
- Logs execution status to `notification_trigger_logs`

**Key Fix:** Converting geography to WKT text using `ST_AsText()`
```sql
ST_AsText(NEW.incident_location::geometry)
```

### 3. Edge Function

**File:** `supabase/functions/send-proximity-notification/index.ts`

**Key Features:**
- Uses FCM v1 API (modern, not deprecated legacy API)
- Authenticates with Firebase using Service Account credentials
- Calculates distances using Haversine formula
- Sends notifications for places within 50km radius
- Detailed logging for debugging

**Dependencies:**
- `@supabase/supabase-js@2` - Database queries
- `google-auth-library@^9` - OAuth2 authentication for FCM

### 4. Flutter App (Notification Service)

**File:** `lib/app/services/notification_service.dart`

**Features:**
- Handles FCM token generation and storage
- Listens for foreground and background messages
- Displays local notifications when app is open
- Persists notifications locally
- Refreshes token on user login

---

## Setup Process

### Phase 1: Firebase Setup

#### 1. Create Firebase Project
- Go to [Firebase Console](https://console.firebase.google.com/)
- Create new project: `your-firebase-project-id`

#### 2. Add Android App
- Package name: `com.togetherthough.lori`
- Download `google-services.json`
- Place in `android/app/`

#### 3. Generate Service Account Key
1. Go to **Project Settings** → **Service Accounts**
2. Click **"Generate new private key"**
3. Download JSON file (contains credentials for Edge Function)

#### 4. Note Key Information
- **Project ID:** `your-firebase-project-id` (from `google-services.json`)
- **Service Account JSON:** Full contents of downloaded file

---

### Phase 2: Supabase Setup

#### 1. Deploy Edge Function
```bash
npx supabase functions deploy send-proximity-notification --no-verify-jwt
```

**Note:** `--no-verify-jwt` is required because the function is invoked by database trigger using service_role key, not user JWT.

#### 2. Set Environment Secrets

**Method 1: Via Dashboard (Recommended)**
- Go to: `https://supabase.com/dashboard/project/your-project-ref/settings/vault/secrets`
- Add secrets manually

**Method 2: Via CLI with Base64 Encoding (For PowerShell Quote Issues)**

```powershell
# 1. Encode the service account JSON to Base64
$json = '{"type":"service_account","project_id":"your-firebase-project-id",...}'
$bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
$base64 = [Convert]::ToBase64String($bytes)
Write-Output $base64

# 2. Set the secrets
npx supabase secrets set FIREBASE_PROJECT_ID="your-firebase-project-id"
npx supabase secrets set FIREBASE_SERVICE_ACCOUNT_KEY_BASE64="PASTE_BASE64_HERE"
```

**Required Secrets:**
- `FIREBASE_PROJECT_ID` - Firebase project ID (e.g., "your-firebase-project-id")
- `FIREBASE_SERVICE_ACCOUNT_KEY_BASE64` - Base64-encoded service account JSON

#### 3. Database Migrations

All migrations are already in `supabase/migrations/`:
- Creates `profiles` table with `fcm_token` column
- Creates `notification_trigger_logs` table
- Creates trigger function and trigger on `reports` table
- Sets up RLS policies

Apply with:
```bash
npx supabase db push
```

---

### Phase 3: App Setup

#### 1. FCM Token Handling

**Token Generation:**
- `NotificationService` gets FCM token on app start
- Token is saved to `profiles` table via `AuthRepository.updateFcmToken()`

**Token Refresh:**
- When user logs in, `AuthProvider` calls `NotificationService.refreshToken()`
- Ensures token is saved after authentication

**Key Code Locations:**
- `lib/app/services/notification_service.dart` - Token management
- `lib/app/data/repositories/auth_repository_impl.dart` - Token storage (UPSERT)
- `lib/app/presentation/providers/auth_provider.dart` - Login refresh

#### 2. Notification Display

**Foreground (App Open):**
- `FirebaseMessaging.onMessage` listener receives FCM message
- Displays local notification using `flutter_local_notifications`

**Background/Terminated (App Closed):**
- Android automatically displays notification
- `FirebaseMessaging.onMessageOpenedApp` handles tap navigation

#### 3. RLS Policies

**Profiles Table:**
```sql
-- Users can SELECT, INSERT, UPDATE their own profile
CREATE POLICY "Users can select own profile" ON profiles
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile" ON profiles
  FOR INSERT WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON profiles
  FOR UPDATE USING (auth.uid() = id);
```

---

## Fixes & Solutions

### Issue 1: FCM Token Not Saving

**Problem:** `.update()` failed silently when profile didn't exist.

**Solution:** Changed to `.upsert()` in `AuthRepositoryImpl.updateFcmToken()`:
```dart
await _supabaseClient.from('profiles').upsert({
  'id': user.id,
  'fcm_token': token,
});
```

---

### Issue 2: Token Not Saved on Login

**Problem:** Token was attempted to be saved before user was logged in.

**Solution:** Added token refresh in `AuthProvider` when user logs in:
```dart
if (user != null) {
  await ServiceLocator().notificationService.refreshToken();
}
```

---

### Issue 3: RLS Policy Blocking Token Save

**Problem:** No RLS policy allowed users to insert/update their own profile.

**Solution:** Created RLS policies allowing users to manage their own profile (see Phase 3, step 3 above).

---

### Issue 4: Legacy FCM API Deprecated (404 Error)

**Problem:** Edge Function used deprecated FCM API (`https://fcm.googleapis.com/fcm/send`), which Google shut down.

**Solution:** Migrated to FCM v1 API:
- Use `https://fcm.googleapis.com/v1/projects/{project_id}/messages:send`
- Authenticate with Service Account using OAuth2 (GoogleAuth library)
- Use structured message format with `message.token` instead of `to`

**Before:**
```typescript
const fcmUrl = 'https://fcm.googleapis.com/fcm/send';
headers: { 'Authorization': `key=${serverKey}` }
body: { to: fcmToken, notification: {...} }
```

**After:**
```typescript
const fcmUrl = `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`;
headers: { 'Authorization': `Bearer ${accessToken}` }
body: { message: { token: fcmToken, notification: {...} } }
```

---

### Issue 5: PowerShell Stripping JSON Quotes

**Problem:** When setting secrets via CLI, PowerShell removed quotes from JSON keys.

**Example:**
```
Expected: {"type":"service_account",...}
Actual:   {type:service_account,...}
```

**Solution:** Base64-encode the JSON before setting as secret:
1. Encode JSON to Base64 in PowerShell
2. Set `FIREBASE_SERVICE_ACCOUNT_KEY_BASE64` secret
3. Edge Function decodes Base64 back to JSON using `atob()`

---

### Issue 6: Proximity Radius Too Small

**Problem:** Edge Function only checked 1km radius.

**Solution:** Changed radius to 50km:
```typescript
if (distance <= 50) {  // Changed from 1km to 50km
  // Send notification
}
```

---

### Issue 7: Binary Geography Format

**Problem:** Trigger was sending binary `incident_location` to Edge Function.

**Solution:** Convert to WKT text format in trigger:
```sql
ST_AsText(NEW.incident_location::geometry)  -- Returns "POINT(lon lat)"
```

---

### Issue 8: Foreground Notifications Not Displaying

**Problem:** Notifications arrived but didn't display when app was open.

**Solution:** Removed `android` null check in `NotificationService`:
```dart
// Before
if (notification != null && android != null) {
  // Show notification
}

// After
if (notification != null) {
  // Always show notification
  await _localNotifications.show(...);
}
```

---

## Testing

### Test 1: SQL Insert Test

Insert a report near your favorite place:

```sql
INSERT INTO reports (
  type,
  incident_location,
  description,
  status,
  timestamp,
  categories
)
VALUES (
  'suspicious_activity',
  ST_GeogFromText('POINT(4.66 52.301)'),  -- Near Hoofddorp
  'TEST REPORT',
  'pending',
  NOW(),
  ARRAY['test']
);
```

### Test 2: Check Edge Function Logs

Go to: `https://supabase.com/dashboard/project/your-project-ref/functions/send-proximity-notification/logs`

**Expected logs:**
```
Processing new report ID: ...
Checking 5 favourite places for proximity...
Place "hoofddorp" for user ...: distance = 0.09km
✅ Report ... is within 50km of place ...
FCM token found for user ...
Using base64 encoded service account key
Getting OAuth2 access token...
Sending FCM v1 request to: https://fcm.googleapis.com/v1/...
FCM Response status: 200
✅ Successfully sent notification to user ...
```

### Test 3: App Foreground Test

1. Open the app
2. Insert test report via SQL
3. Check Flutter console for:
   ```
   I/flutter: Got a message whilst in the foreground!
   I/flutter: Message data: {reportId: ...}
   I/flutter: Showing local notification: Suspicious Activity Nearby
   I/flutter: Local notification shown successfully
   ```
4. Notification should appear on device

### Test 4: App Background/Closed Test

1. Close the app completely
2. Insert test report via SQL
3. Notification should appear in notification tray
4. Tap notification → app opens and navigates to report

---

## Troubleshooting

### No Notification Received

**Check 1: FCM Token Saved?**
```sql
SELECT email, fcm_token IS NOT NULL as has_token, LENGTH(fcm_token) as token_length
FROM auth.users au
JOIN profiles p ON p.id = au.id
WHERE au.email = 'your-email@gmail.com';
```

**Check 2: Trigger Fired?**
```sql
SELECT * FROM notification_trigger_logs
ORDER BY created_at DESC LIMIT 5;
```

**Check 3: Edge Function Called?**
```sql
SELECT id, status_code, created
FROM net._http_response
ORDER BY created DESC LIMIT 3;
```

**Check 4: Distance Calculation**
```sql
SELECT 
  fp.name,
  ST_Distance(
    ST_GeogFromText('POINT(4.66 52.301)'),
    ST_SetSRID(ST_MakePoint(fp.longitude, fp.latitude), 4326)::geography
  ) / 1000 as distance_km
FROM favourite_places fp
WHERE fp.user_id = 'YOUR_USER_ID';
```

### Edge Function Returns 200 But No Notification

**Check Flutter Console:**
- Is message received? Look for "Got a message whilst in the foreground!"
- If yes, check notification permissions
- If no, check FCM token is correct and not expired

**Check Notification Permissions:**
- Android Settings → Apps → Lori → Notifications → Enabled

### JSON Parse Error in Edge Function

**Symptom:** `SyntaxError: Expected property name or '}' in JSON at position 1`

**Cause:** Service account key has invalid JSON (quotes stripped).

**Solution:** Use Base64 encoding method (see Phase 2, Setup).

### RLS Policy Error

**Symptom:** `new row violates row-level security policy for table "profiles"`

**Solution:** Run `FIX_RLS_POLICIES.sql` to create proper RLS policies.

---

## Configuration Summary

### Firebase
- **Project ID:** `your-firebase-project-id`
- **Package Name:** `com.togetherthough.lori`
- **FCM API:** v1 (modern, OAuth2-based)

### Supabase
- **Project:** `your-project-ref`
- **Edge Function:** `send-proximity-notification`
- **Secrets:** `FIREBASE_PROJECT_ID`, `FIREBASE_SERVICE_ACCOUNT_KEY_BASE64`

### App
- **FCM Token:** Saved to `profiles.fcm_token` on login
- **Notification Channel:** "high_importance_channel"
- **Foreground Handler:** Displays local notification
- **Background Handler:** Auto-handled by Android

---

## Key Files Reference

### Backend
- `supabase/functions/send-proximity-notification/index.ts` - Edge Function
- `supabase/migrations/20250713021500_add_fcm_tokens.sql` - Profiles table
- `supabase/migrations/20250713120933_add_logging_to_trigger_again.sql` - Trigger

### App
- `lib/app/services/notification_service.dart` - FCM handling
- `lib/app/data/repositories/auth_repository_impl.dart` - Token storage
- `lib/app/presentation/providers/auth_provider.dart` - Login token refresh
- `android/app/google-services.json` - Firebase config

### SQL Scripts (for debugging)
- `DEBUG_NOTIFICATION_FLOW.sql` - Complete diagnostic script
- `SIMPLE_INSERT_TEST.sql` - Quick test insert
- `FIX_RLS_POLICIES.sql` - Fix profile RLS policies

---

## Security Notes

1. **Edge Function JWT:** Deployed with `--no-verify-jwt` because it's invoked by database trigger, not client. The `service_role` key is used.

2. **Service Account Key:** Stored as base64-encoded secret in Supabase. Never commit to git.

3. **RLS Policies:** Ensure users can only update their own profile (`auth.uid() = id`).

4. **FCM Tokens:** Stored securely in profiles table with RLS. Only readable by owning user.

---

## Deployment Checklist

- [ ] Firebase project created and Android app added
- [ ] Service account key downloaded
- [ ] Edge Function deployed
- [ ] Supabase secrets set (FIREBASE_PROJECT_ID, FIREBASE_SERVICE_ACCOUNT_KEY_BASE64)
- [ ] Database migrations applied
- [ ] RLS policies configured
- [ ] App has google-services.json
- [ ] App requests notification permissions
- [ ] FCM token saving tested
- [ ] End-to-end notification flow tested

---

## Success Criteria

✅ **Backend:**
- Edge Function returns 200 status
- Edge Function logs show "Successfully sent notification"
- FCM returns message ID in response

✅ **App:**
- FCM token saved to database after login
- Flutter console shows "Got a message whilst in the foreground!"
- Local notification displays when app is open
- System notification appears when app is closed

✅ **User Experience:**
- User receives notification within 5-10 seconds of report creation
- Notification appears even if app is closed
- Tapping notification opens app and navigates to report

---

**Document Version:** 1.0  
**Last Updated:** November 17, 2025  
**Status:** ✅ Fully Implemented and Tested
