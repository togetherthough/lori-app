# ⚡ Quick Fix - Do This Now

## ✅ Good News
- Your `profiles` table exists correctly ✓

## ❌ Issue Found
- `favourite_places` table is missing `latitude` and `longitude` columns
- The previous fix script had wrong syntax (now fixed)

---

## 🔧 Run This Fix Right Now

### Step 1: Open Supabase Dashboard
**Correct URL:** https://supabase.com/dashboard/project/your-project-ref
(Note: No "lapr" prefix - that was wrong)

### Step 2: Go to SQL Editor
- Click **SQL Editor** in the left sidebar
- Click **New Query**

### Step 3: Run the Fixed Script
Open this file: **`FIX_LATITUDE_LONGITUDE.sql`**

Copy the entire contents and paste into SQL Editor, then click **Run**.

**This will:**
- ✓ Add latitude and longitude columns
- ✓ Extract coordinates from existing favourite places
- ✓ Create a trigger for future places
- ✓ Show you the results

---

## 📋 After Running the Fix

You should see output like:
```
id | name | latitude | longitude | status
---|------|----------|-----------|--------
... | Home | 51.5074  | -0.1278   | ✓ Coordinates populated successfully
```

- [ ] ✓ All favourite places show coordinates
- [ ] ✓ Status says "Coordinates populated successfully"

---

## 🎯 Next Steps After Fix

Once the fix is complete, you can test notifications:

### 1. Verify You Have a Favourite Place
In the Lori app:
- Account → Favourite Places
- Should see your saved place(s)

**If no places:** Add one now
- Tap "+ Add Favourite Place"
- Search for your home or current location
- Save it

### 2. Check It Has Coordinates (in SQL Editor)
```sql
SELECT name, latitude, longitude 
FROM favourite_places
ORDER BY created_at DESC;
```

Should show your place with lat/lon numbers.

### 3. Submit Test Report
In Lori app:
- Go to Map tab
- Make sure you're near your favourite place (within 1km)
- Submit a suspicious activity report
- **Wait 10 seconds**
- You should receive a push notification! 🔔

### 4. If No Notification
Run this to diagnose:
```sql
-- See file: 04_after_test_report.sql
-- Don't forget to change 'your-email@example.com' to your actual email
```

Or check logs:
```powershell
cd c:\Users\<user>\Desktop\lori
.\supabase.exe functions logs send-proximity-notification
```

---

## 🆘 Still Having Issues?

**If the fix script gives an error:**
- Copy the FULL error message
- Let me know

**If coordinates are still NULL after fix:**
- Your favourite places might not have location data
- Try deleting and re-adding the favourite place in the app

**If you get "function does not exist" error:**
- Your Supabase project might not have PostGIS extension enabled
- Try: `CREATE EXTENSION IF NOT EXISTS postgis;`

---

## ✅ Quick Checklist

Before testing notifications, verify:
- [ ] Ran `FIX_LATITUDE_LONGITUDE.sql` successfully
- [ ] favourite_places table shows latitude and longitude columns
- [ ] Your saved places have non-null coordinates
- [ ] You have at least one favourite place in the app
- [ ] Your profile has an FCM token (check with `02_check_my_setup.sql`)

**All checked?** → Go submit a test report near your favourite place! 🚀
