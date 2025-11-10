# 🚀 START HERE - Complete Notification Test

Follow these steps **in order**. I've created SQL scripts to make this easy.

---

## ⚙️ STEP 1: Verify Database Setup (5 minutes)

### 1. Open Supabase Dashboard
- Go to: https://supabase.com/dashboard/project/your-project-ref
- Click: **SQL Editor** (left sidebar)

### 2. Run Setup Check
- Click: **New Query**
- Open file: `c:\Users\<user>\Desktop\lori\02_check_my_setup.sql`
- **IMPORTANT:** Change `'your-email@example.com'` to your actual email (appears 5 times in the script)
- Copy entire script
- Paste into SQL Editor
- Click: **Run** (or press Ctrl+Enter)

### 3. Review Results
Look at the output and check:

- [ ] ✓ "profiles table exists (CORRECT)" 
- [ ] ✓ "user_profiles does not exist (CORRECT)"
- [ ] ✓ "FCM token exists" 
- [ ] ✓ "latitude column exists"
- [ ] ✓ "longitude column exists"
- [ ] ✓ "Notification trigger exists"

### 4. If ANY checks show ✗ (red X):
- Run the fix script: `03_fix_schema_if_needed.sql`
- Then run `02_check_my_setup.sql` again to verify

**⚠️ DO NOT PROCEED until all checks show ✓**

---

## 📱 STEP 2: Verify App Setup (2 minutes)

### 1. Check FCM Token in App
From the results of Step 1, look for:
```
YOUR USER ID | [some-long-uuid]
FCM TOKEN CHECK | ✓ FCM token exists
```

**If FCM token is NULL:**
1. Force close the Lori app completely
2. Reopen the app and wait 30 seconds
3. Go back to SQL Editor and re-run `02_check_my_setup.sql`

### 2. Add Favourite Place
**In Lori app:**
1. Open app → **Account** tab
2. Scroll to: **Favourite Places**
3. Tap: **+ Add Favourite Place** (or similar button)
4. Search for: Your home address or current location
5. Select from results → **Save**

### 3. Verify Favourite Place Has Coordinates
Back in SQL Editor, run `02_check_my_setup.sql` again.

Look for:
```
YOUR PLACES | [Place Name] | [latitude number] | [longitude number] | ✓ Has coordinates
```

- [ ] ✓ Favourite place shows up with coordinates

**If coordinates are NULL, run:** `03_fix_schema_if_needed.sql`

---

## 🧪 STEP 3: Submit Test Report (3 minutes)

### 1. Important: Understand the Range
Your test report must be within **1km** of your favourite place.

**Option A:** Test from home (easiest if favourite place is your home)
**Option B:** Go to/near your favourite place before testing

### 2. Submit Report in App
1. Open Lori app → **Map** tab
2. Make sure your location is visible on the map
3. If needed, pan the map so the marker is near your favourite place
4. Tap: **Report** button (or "+" or similar)
5. Fill in report details:
   - Type: Suspicious Activity
   - Description: "Test notification"
6. **Submit** the report

### 3. Wait for Notification
**Expected:** Within 5-10 seconds, you should see:
- Push notification banner
- Notification sound/vibration
- Notification in system tray

---

## 🔍 STEP 4: Verify & Troubleshoot (if needed)

### A. If you received notification: 🎉 SUCCESS!
- [ ] ✓ Notification received
- [ ] ✓ Tapping it opens the app
- [ ] ✓ Navigate to Account → Notification History (if available)

**You're done! Notifications are working.**

---

### B. If NO notification after 30 seconds:

#### Check 1: Was Report Created?
In SQL Editor, run: `04_after_test_report.sql`
(Don't forget to change the email!)

Look for:
```
LATEST REPORT | [report-id] | Report created successfully
```

#### Check 2: Was Trigger Called?
In the same results, look for:
```
TRIGGER LOGS | Trigger started for new report
TRIGGER LOGS | Successfully called http_post
```

**If no trigger logs:** Your database trigger isn't working. Report this.

#### Check 3: Was Report Close Enough?
In the same results, look for:
```
DISTANCE CHECK | [Place Name] | [X.XX km] | ✓ Within 1km - should trigger notification
```

**If it says "Too far":** You need to submit a report closer to your favourite place.

#### Check 4: Check Edge Function Logs
Open PowerShell:
```powershell
cd c:\Users\<user>\Desktop\lori
.\supabase.exe functions logs send-proximity-notification --limit 20
```

Look for recent entries:
- "Processing new report ID: ..."
- "FCM token found for user..."
- "Successfully sent notification..."

**If you see errors:** Note the error message.

---

## 📋 Common Issues & Fixes

| Problem | Solution |
|---------|----------|
| "FCM token is NULL" | Restart app, wait 30 seconds, check again |
| "latitude column MISSING" | Run `03_fix_schema_if_needed.sql` |
| "user_profiles still exists" | Run `03_fix_schema_if_needed.sql` |
| "Too far - will NOT trigger" | Submit report closer to favourite place |
| "No trigger logs" | Database trigger not firing - may need manual fix |
| Edge function shows "No FCM token" | Profile not created - check user exists in profiles table |

---

## 🆘 Quick Reference

**Files created for you:**
- `START_HERE.md` ← You are here
- `VERIFICATION_STEPS.md` ← Detailed reference
- `02_check_my_setup.sql` ← Main check script
- `03_fix_schema_if_needed.sql` ← Fix common issues
- `04_after_test_report.sql` ← Post-test diagnostics

**Key URLs:**
- Dashboard: https://supabase.com/dashboard/project/your-project-ref
- Functions: https://supabase.com/dashboard/project/your-project-ref/functions
- SQL Editor: https://supabase.com/dashboard/project/your-project-ref/sql

**Key Commands:**
```powershell
# View Edge Function logs
.\supabase.exe functions logs send-proximity-notification

# View all secrets
.\supabase.exe secrets list
```

---

## ✅ Success Checklist

Before you can expect notifications to work, ALL must be true:

Database Setup:
- [ ] `profiles` table exists (not `user_profiles`)
- [ ] `favourite_places` has `latitude` and `longitude` columns
- [ ] Database trigger exists and is enabled

Your Account:
- [ ] Your user has an `fcm_token` in profiles table
- [ ] You have at least one favourite place
- [ ] Favourite place has valid lat/lon coordinates

Test Report:
- [ ] Report was created successfully
- [ ] Report is within 1km of favourite place
- [ ] Trigger logs show "Successfully called http_post"
- [ ] Edge Function logs show "Successfully sent notification"

Final Result:
- [ ] 🎉 **Push notification received!**

---

**Ready? Start with STEP 1 above!** ⬆️
