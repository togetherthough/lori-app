# 🔥 Setup FCM v1 API (Modern Firebase)

The legacy FCM API is deprecated. We've updated the Edge Function to use FCM v1 API.

---

## 📋 Step 1: Get Firebase Service Account Key

### 1. Go to Firebase Console
https://console.firebase.google.com/

### 2. Select Your Project

### 3. Go to Project Settings
Click **⚙️** (gear icon) → **Project settings**

### 4. Go to Service Accounts Tab
Click **Service accounts** tab

### 5. Generate New Private Key
- Click **"Generate new private key"**
- Click **"Generate key"** in the confirmation dialog
- A JSON file will download (e.g., `your-project-firebase-adminsdk-xxxxx.json`)

### 6. Open the JSON File
It should look like:
```json
{
  "type": "service_account",
  "project_id": "your-project-id",
  "private_key_id": "...",
  "private_key": "-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n",
  "client_email": "firebase-adminsdk-xxxxx@your-project.iam.gserviceaccount.com",
  "client_id": "...",
  "auth_uri": "https://accounts.google.com/o/oauth2/auth",
  "token_uri": "https://oauth2.googleapis.com/token",
  ...
}
```

---

## 🔑 Step 2: Set Supabase Secrets

### 1. Get Your Firebase Project ID
From the JSON file, copy the `"project_id"` value (e.g., `"lori-app-12345"`)

### 2. Get the Entire JSON Content
Copy the **entire contents** of the JSON file

### 3. Set Secrets in Supabase

Run these commands in your terminal:

```bash
# Set Firebase Project ID
npx supabase secrets set FIREBASE_PROJECT_ID="your-project-id-here"

# Set Firebase Service Account Key (paste the entire JSON as a single line)
npx supabase secrets set FIREBASE_SERVICE_ACCOUNT_KEY='{"type":"service_account","project_id":"...paste entire JSON here..."}'
```

**IMPORTANT:** 
- Wrap the JSON in single quotes `'...'` 
- Make sure it's valid JSON (no line breaks in the middle of strings)
- Include all quotes and escapes

---

## 🚀 Step 3: Deploy Updated Edge Function

```bash
npx supabase functions deploy send-proximity-notification --no-verify-jwt
```

---

## 🧪 Step 4: Test

### In your app or via SQL:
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
  ST_GeogFromText('POINT(4.66 52.301)'),
  'FCM V1 TEST',
  'pending',
  NOW(),
  ARRAY['test']
);
```

### Check Edge Function Logs:
https://supabase.com/dashboard/project/your-project-ref/functions/send-proximity-notification/logs

**You should see:**
```
Getting OAuth2 access token...
Sending FCM v1 request to: https://fcm.googleapis.com/v1/projects/.../messages:send
FCM Response status: 200
✅ Successfully sent notification to user ...
```

---

## 📱 You Should Get a Notification! 🔔

If you see status 200 in the logs, the notification was sent successfully!
