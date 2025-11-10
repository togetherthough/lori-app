# How to Check Edge Function Logs

The database trigger IS working and calling the Edge Function successfully!

But we need to see what's happening INSIDE the Edge Function.

## Check Edge Function Logs in Dashboard

1. **Go to:** https://supabase.com/dashboard/project/your-project-ref/functions

2. **Click on:** `send-proximity-notification`

3. **Look for:** "Logs" or "Invocations" tab

4. **You should see recent invocations** with request IDs: 8, 6, 5, etc.

5. **Click on each invocation** to see:
   - Request body (the report data)
   - Response
   - Console logs
   - Any errors

## What to Look For:

### ✅ Success Indicators:
- "Processing new report ID: ..."
- "Found X favourite places within 1km"
- "FCM token found for user ..."
- "Successfully sent notification to user ..."

### ❌ Failure Indicators:
- "No favourite places found within 1km"
- "No FCM token found for user ..."
- "Failed to send notification. Status: XXX"
- Any error messages about latitude/longitude being undefined
- Firebase/FCM errors

---

## Alternative: Check Using pgnet Response

The Edge Function logs might also be in the pgnet response table:

Run this SQL:
```sql
SELECT 
  id as request_id,
  created,
  status_code,
  content::text as response_body
FROM net._http_response
WHERE id IN (8, 6, 5, 4, 3)
ORDER BY id DESC;
```

This shows the HTTP responses from your Edge Function calls.

**Expected for success:**
- status_code: 200
- response_body: Contains "success" or confirmation message

**Expected for failure:**
- status_code: 400, 500, etc.
- response_body: Error message

---

## Most Likely Issues:

Based on what we know:

1. **No FCM token** - Your profile doesn't have an FCM token saved
   - Fix: Restart the app, wait 30 seconds
   
2. **Favourite places missing coordinates** - latitude/longitude are NULL
   - We fixed this earlier, but verify with CHECK_EDGE_FUNCTION_DATA.sql

3. **Edge Function can't query database** - Missing environment secrets
   - PROJECT_URL, SERVICE_ROLE_KEY not set

4. **Distance calculation error** - Bug in the Haversine formula in Edge Function

5. **FCM notification failed** - Wrong FCM_SERVER_KEY or expired token

---

## Next Steps:

1. **Run:** `CHECK_EDGE_FUNCTION_DATA.sql` (to verify data is correct)
2. **Check Dashboard:** Edge Function logs (to see actual execution errors)
3. **Report back:** What errors you see in the Edge Function logs
