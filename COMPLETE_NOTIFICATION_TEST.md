# 🎯 Complete Notification Test - Database Method

The system **already uses the incident location** (not GPS location) for notifications!

Your previous test failed because:
- Incident was in San Francisco 🇺🇸
- Your favourite places are in Europe 🇪🇺
- Distance: 8,000+ km (way beyond 1km threshold)

---

## ✅ Test With Database Insert (Instant Results)

This will insert a report near your Hoofddorp favourite place and trigger the notification system.

### Step 1: Insert Test Report Near Hoofddorp

In Supabase SQL Editor, run:

**File:** `INSERT_TEST_REPORT_NEAR_HOOFDDORP.sql`

```sql
-- This places an incident 0.5km from Hoofddorp center
INSERT INTO reports (incident_location)
VALUES (
  ST_SetSRID(
    ST_MakePoint(4.6600, 52.3010),
    4326
  )::geography
);
```

Click **Run**

**Expected:** "Query executed successfully"

---

### Step 2: Check Results

Run: **`CHECK_IF_NOTIFICATION_SENT.sql`**

Look for:
1. **LATEST REPORT** - Should show coordinates near Hoofddorp (52.30, 4.66)
2. **TRIGGER LOGS** - Should show:
   - "Trigger started for new report"
   - "Successfully called http_post"
3. **DISTANCE TO PLACES** - Should show:
   ```
   hoofddorp | 0.50 km | 🔔 YOU SHOULD GET NOTIFIED!
   ```

---

### Step 3: Check Edge Function Logs

Open PowerShell:
```powershell
cd c:\Users\<user>\Desktop\lori
.\supabase.exe functions logs send-proximity-notification --limit 30
```

**Look for recent entries (last few lines):**

✅ **Success indicators:**
- `"Processing new report ID: ..."`
- `"Report [id] is within 1km of place [place-id] for user [user-id]"`
- `"FCM token found for user [user-id]. Sending notification."`
- `"Successfully sent notification to user [user-id]"`

❌ **Failure indicators:**
- `"No FCM token found for user ..."`
- `"Failed to send notification. Status: 400/401/..."`
- `"No favourite places found"`

---

### Step 4: Check Your Phone

Within 5-10 seconds you should see:
- 🔔 Push notification banner
- 📱 Notification in system tray
- 📲 In-app notification (Account → Notification History)

---

## 🔍 Troubleshooting

### If Trigger Logs Show Success But No Edge Function Activity

The trigger called the Edge Function, but the function might not be executing. Check:

1. **Edge Function is deployed:**
   ```powershell
   .\supabase.exe functions list
   ```
   Should show `send-proximity-notification` with recent version

2. **Secrets are set:**
   ```powershell
   .\supabase.exe secrets list
   ```
   Should show: FCM_SERVER_KEY, PROJECT_URL, SERVICE_ROLE_KEY

---

### If Edge Function Logs Show "No FCM token found"

Your profile doesn't have an FCM token saved.

**Fix:**
1. Force close Lori app completely
2. Reopen and wait 30 seconds
3. Check database:
   ```sql
   SELECT fcm_token FROM profiles 
   JOIN auth.users ON auth.users.id = profiles.id
   WHERE auth.users.email = 'your-email@example.com';
   ```
4. Should show a long token string (not NULL)

---

### If Edge Function Logs Show "Failed to send notification"

FCM (Firebase Cloud Messaging) rejected the notification.

**Common causes:**
- Invalid FCM_SERVER_KEY
- Token expired (user needs to reopen app)
- Firebase project not properly configured

**Fix:**
1. Verify FCM_SERVER_KEY in Supabase secrets matches Firebase Console
2. Restart the app to refresh the token
3. Check Firebase Console → Cloud Messaging is enabled

---

### If No Trigger Logs Appear

The database trigger isn't firing.

**Check trigger exists:**
```sql
SELECT tgname, tgenabled 
FROM pg_trigger 
WHERE tgrelid = 'reports'::regclass;
```

Should show a trigger with name containing "notification" and `tgenabled = 'O'`

**If missing, recreate trigger:**
```sql
CREATE OR REPLACE FUNCTION handle_new_report_for_notification()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  edge_function_url text := 'https://your-project-ref.supabase.co/functions/v1/send-proximity-notification';
  request_id bigint;
BEGIN
  INSERT INTO notification_trigger_logs (log_message, metadata)
  VALUES ('Trigger started for new report.', jsonb_build_object('report_id', new.id));

  BEGIN
    SELECT net.http_post(
      url := edge_function_url,
      body := row_to_json(new)::jsonb
    ) INTO request_id;

    INSERT INTO notification_trigger_logs (log_message, metadata)
    VALUES ('Successfully called http_post.', jsonb_build_object('request_id', request_id));
  EXCEPTION
    WHEN others THEN
      INSERT INTO notification_trigger_logs (log_message, metadata)
      VALUES ('Error during http_post.', jsonb_build_object('error_message', SQLERRM));
  END;

  RETURN new;
END;
$$;

CREATE TRIGGER notify_users_on_new_report
AFTER INSERT ON reports
FOR EACH ROW
EXECUTE FUNCTION handle_new_report_for_notification();
```

---

## ✅ Success Checklist

After inserting the test report, verify:

- [ ] Report created with coordinates near Hoofddorp (~52.30, ~4.66)
- [ ] Trigger logs show "Successfully called http_post"
- [ ] Distance calculation shows "🔔 YOU SHOULD GET NOTIFIED!" for hoofddorp
- [ ] Edge Function logs show "Successfully sent notification"
- [ ] Push notification received on your phone

**All checked?** 🎉 **Notifications are fully working!**

---

## 📱 Testing in the App (Alternative Method)

If you prefer to test through the app:

1. **Open Lori app** → Map tab
2. **Search for:** "Hoofddorp, Netherlands"
3. **Tap on the map** to place incident marker at Hoofddorp location
4. **Fill out report:**
   - Type: Suspicious Activity
   - Description: "Test near home"
5. **Submit**

This should create a report with incident_location = Hoofddorp coordinates.

The system will calculate distance from that incident location to your favourite places and notify you since Hoofddorp is one of your favourites!

---

## 🌍 How the System Works (Summary)

```
1. User submits report with incident_location (map pin placement)
   ↓
2. Database trigger fires
   ↓
3. Edge Function receives incident_location
   ↓
4. Calculates distance: incident_location ↔ all favourite_places
   ↓
5. If distance ≤ 1km: Send FCM notification to that user
   ↓
6. User receives push notification on their phone
```

**Key Point:** The system uses **incident_location** (where the incident happened), NOT the reporter's GPS location!

---

## 🎯 Next Steps

1. **Run:** `INSERT_TEST_REPORT_NEAR_HOOFDDORP.sql`
2. **Run:** `CHECK_IF_NOTIFICATION_SENT.sql`
3. **Check:** Edge Function logs in PowerShell
4. **Verify:** Notification on your phone

Let me know the results! 🚀
