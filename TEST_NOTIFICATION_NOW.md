# 🎯 Test Notification Now - Final Steps

Great progress! Everything before the test worked smoothly. Now let's test!

---

## ✅ What's Working
- ✓ Database schema is correct
- ✓ Your email is set: `your-email@example.com`
- ✓ Ready to test!

## ⚠️ Issue Fixed
The `reports` table doesn't have a `created_at` column. I've fixed the query to use `id` instead.

---

## 🧪 STEP 1: Submit Test Report in App

### Before You Start - Check Distance!
Your test report MUST be within **1km** of your favourite place or it won't send a notification.

**To check your favourite place location:**
Run this in SQL Editor:
```sql
SELECT name, latitude, longitude 
FROM favourite_places;
```

Note the lat/lon numbers - your report needs to be near these coordinates.

### Submit the Report
1. **Open Lori app**
2. **Go to Map tab**
3. **Make sure** your location pin is near your favourite place (within 1km)
4. **Tap Report button** (or "+" or similar)
5. **Fill in details:**
   - Type: Suspicious Activity
   - Description: "Test notification"
   - Location: Should auto-populate
6. **Submit** the report
7. **Wait 10 seconds** for notification 🔔

---

## 🔔 STEP 2: Did You Get a Notification?

### ✅ If YES - Notifications Work! 🎉
You're done! The system is fully functional.

To verify:
- [ ] Notification appeared in system tray
- [ ] Tapping it opens the app
- [ ] You can see it in Account → Notification History (if that screen exists)

---

### ❌ If NO - Let's Diagnose

Run the **FIXED** query in SQL Editor:

**Use this file:** `AFTER_TEST_FIXED.sql`

Or copy this:
```sql
-- 1. Check if report was created
SELECT 'LATEST REPORT' as info,
  id,
  incident_location,
  'Report created successfully' as status
FROM reports
ORDER BY id DESC
LIMIT 1;

-- 2. Check trigger fired
SELECT 'TRIGGER LOGS' as info,
  created_at,
  log_message,
  metadata
FROM notification_trigger_logs
ORDER BY created_at DESC
LIMIT 5;

-- 3. Calculate distance
WITH latest_report AS (
  SELECT 
    id,
    incident_location,
    ST_Y(incident_location::geometry) as report_lat,
    ST_X(incident_location::geometry) as report_lon
  FROM reports
  ORDER BY id DESC
  LIMIT 1
)
SELECT 
  'DISTANCE CHECK' as info,
  fp.name as favourite_place,
  ROUND(
    6371 * acos(
      cos(radians(lr.report_lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(lr.report_lon)) + 
      sin(radians(lr.report_lat)) * sin(radians(fp.latitude))
    )::numeric, 
    2
  ) AS distance_km,
  CASE 
    WHEN 6371 * acos(
      cos(radians(lr.report_lat)) * cos(radians(fp.latitude)) * 
      cos(radians(fp.longitude) - radians(lr.report_lon)) + 
      sin(radians(lr.report_lat)) * sin(radians(fp.latitude))
    ) <= 1.0
    THEN '✓ Within 1km - SHOULD trigger notification'
    ELSE '✗ Too far - will NOT trigger notification'
  END as should_notify
FROM favourite_places fp
CROSS JOIN latest_report lr
WHERE fp.latitude IS NOT NULL AND fp.longitude IS NOT NULL
ORDER BY distance_km;

-- 4. Check FCM token
SELECT 'FCM TOKEN STATUS' as info,
  CASE 
    WHEN p.fcm_token IS NOT NULL THEN '✓ FCM token exists'
    ELSE '✗ FCM token missing'
  END as status,
  LEFT(p.fcm_token, 50) || '...' as token_preview
FROM profiles p
JOIN auth.users au ON au.id = p.id
WHERE au.email = 'your-email@example.com'
LIMIT 1;
```

---

## 🔍 Interpret the Results

### Check 1: LATEST REPORT
Should show your test report with ID and location.
- **✓ If shows report:** Good, report was created
- **✗ If no rows:** Report didn't save - try again

### Check 2: TRIGGER LOGS
Should show:
- "Trigger started for new report"
- "Successfully called http_post"

- **✓ If both present:** Trigger fired correctly
- **✗ If no logs:** Trigger didn't fire - there's a problem
- **✗ If error in logs:** Note the error message

### Check 3: DISTANCE CHECK
Most important! Shows distance to your favourite place(s).

**Example output:**
```
DISTANCE CHECK | Home | 0.35 km | ✓ Within 1km - SHOULD trigger notification
```

- **✓ If "Within 1km":** Distance is good, should have triggered
- **✗ If "Too far":** This is why no notification! Submit closer to home.

### Check 4: FCM TOKEN STATUS
Should show "✓ FCM token exists"

- **✗ If missing:** Restart app, wait 30 seconds, check again

---

## 🔧 Common Issues

| Issue | Solution |
|-------|----------|
| "Too far - will NOT trigger" | Submit report closer to favourite place (within 1km radius) |
| No trigger logs | Database trigger isn't working - may need manual investigation |
| "FCM token missing" | Restart app completely, wait 30 seconds |
| No report created | App issue - check app logs or try submitting again |
| Trigger logs show error | Check the error message in metadata column |

---

## 🚀 Check Edge Function Logs

Even if database shows success, check Edge Function execution:

```powershell
cd c:\Users\<user>\Desktop\lori
.\supabase.exe functions logs send-proximity-notification --limit 20
```

**Look for:**
- "Processing new report ID: [your-report-id]"
- "Report is within 1km of place [place-id] for user [user-id]"
- "FCM token found for user [user-id]. Sending notification."
- "Successfully sent notification to user [user-id]"

**If you see errors:**
- "No favourite places found" → Add a favourite place in app
- "No FCM token found" → Restart app
- "Failed to send notification" → FCM_SERVER_KEY might be wrong
- HTTP error codes → Firebase issue

---

## 📋 Quick Checklist

Before expecting a notification:
- [ ] Favourite place exists with lat/lon
- [ ] FCM token exists in your profile
- [ ] Report submitted within 1km of favourite place
- [ ] Trigger logs show "Successfully called http_post"
- [ ] Edge Function logs show "Successfully sent notification"

**All checked and still no notification?**
- Check Android notification permissions are granted
- Try force-closing and reopening the app
- Check Firebase Cloud Messaging is enabled in Firebase Console

---

## 🎉 Success!

If you receive the notification, you're done! The entire system is working:
- ✓ Database schema correct
- ✓ FCM tokens saving
- ✓ Favourite places with coordinates
- ✓ Database trigger firing
- ✓ Edge Function executing
- ✓ Notifications delivering

**Want to test again?**
1. Delete the test report (or just submit another one)
2. Make sure it's within 1km
3. Wait 10 seconds
4. You should get another notification!
