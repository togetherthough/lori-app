# Google Sign-In Dark Mode Setup

## Current Status
✅ Dark mode configured for WebView fallback
✅ Native Google Sign-In implementation added
⚠️ SHA-1 certificate needs to be configured for native account picker

## Why You're Seeing the WebView
The Google Sign-In is showing a white web form instead of the native Android account picker because the SHA-1 certificate fingerprint hasn't been added to your Google Cloud Console / Firebase project.

## Steps to Enable Native Account Picker (Dark Mode)

### Step 1: Get Your SHA-1 Certificate

Run this command in the project root:

```bash
cd android
./gradlew signingReport
```

Or on Windows PowerShell:

```powershell
cd android
.\gradlew.bat signingReport
```

Look for the **debug** configuration output and copy the **SHA-1** fingerprint. It will look like:
```
SHA1: A1:B2:C3:D4:E5:F6...
```

### Step 2: Add SHA-1 to Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: `your-firebase-project-id`
3. Click on Project Settings (gear icon)
4. Scroll down to "Your apps"
5. Select your Android app (`com.togetherthough.lori`)
6. Scroll to "SHA certificate fingerprints"
7. Click "Add fingerprint"
8. Paste your SHA-1 fingerprint
9. Click Save

### Step 3: Verify Google Cloud Console OAuth

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Select your project
3. Go to **APIs & Services** → **Credentials**
4. Find your **Android** OAuth 2.0 Client
5. Make sure it has:
   - **Package name**: `com.togetherthough.lori`
   - **SHA-1 fingerprint**: The one you just copied
6. If it doesn't exist, create one with these details

### Step 4: Download Updated google-services.json (if needed)

After adding the SHA-1:
1. Go back to Firebase Console
2. Download the updated `google-services.json`
3. Replace the file at: `android/app/google-services.json`

### Step 5: Test

1. Uninstall the app from your device/emulator
2. Rebuild and run:
   ```bash
   flutter clean
   flutter run
   ```
3. Tap "Sign in with Google"
4. You should now see the **native Android account picker in dark mode**!

## What I've Configured

### Dark Mode Support
- ✅ App theme uses `Theme.AppCompat.DayNight`
- ✅ WebView dark mode forced when system is in dark mode
- ✅ All system UI respects dark mode

### Native Google Sign-In
- ✅ `google_sign_in` package configured
- ✅ Uses system account picker (once SHA-1 is configured)
- ✅ Scopes configured for email and profile
- ✅ Supabase authentication integrated

## Troubleshooting

### Still seeing WebView?
- Double-check SHA-1 is correct
- Make sure you added it to the **Android** app in Firebase, not iOS
- Try deleting and reinstalling the app
- Clear Google Play Services cache: Settings → Apps → Google Play Services → Storage → Clear Cache

### WebView still in light mode?
- Make sure your device/emulator is in dark mode: Settings → Display → Dark theme
- The WebView will only appear dark if the system is in dark mode

## Notes
- The native picker is dark automatically when using dark mode
- The WebView fallback also supports dark mode (configured via WebViewConfigPlugin)
- Once SHA-1 is configured, you'll get the much better native experience
