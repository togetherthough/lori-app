# Setup guide

Everything needed to build Lori and run its backend. The [README](../README.md) has the short version.

## 1. Development environment

| Tool | Version |
|---|---|
| Flutter SDK | 3.27 or newer |
| JDK | 17 |
| Android Studio | Latest stable, with the Android SDK and command-line tools |
| Android NDK | 27.0.12077973 (Gradle downloads it automatically) |
| Node.js | Any current LTS, for `npx supabase` |

Accept the Android SDK licenses once:

```bash
flutter doctor --android-licenses
```

### Emulator

Create the virtual device in Android Studio (**Tools → Device Manager**) with an **x86_64** system image. Flutter no longer supports 32-bit x86 images.

## 2. App configuration

### `.env`

Copy `.env.example` to `.env`. The app reads:

| Variable | Used for |
|---|---|
| `SUPABASE_URL`, `SUPABASE_ANON_KEY` | Supabase client (`lib/main.dart`) |
| `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID` | Firebase initialisation on Android |
| `PLACES_API_KEY` | Place search (`location_provider.dart`) |
| `GOOGLE_WEB_CLIENT_ID` | Google sign-in (`auth_repository_impl.dart`) |

`.env` is listed as a Flutter asset, so it ends up inside the built app. Keep server secrets out of it.

### Firebase

1. In the Firebase console, add an Android app with package name `com.togetherthough.lori` (or your own).
2. Copy its API key, app ID, sender ID and project ID into the `FIREBASE_*` values in `.env`. `lib/main.dart` initialises Firebase from these, so no generated `firebase_options.dart` is needed.
3. Optionally download `google-services.json` into `android/app/` (gitignored). The Google Services Gradle plugin is applied only when the file exists.

### Google sign-in

Without the right SHA-1 fingerprint, Google sign-in falls back to a web form instead of the native account picker.

1. Get the debug SHA-1:

   ```bash
   cd android
   ./gradlew signingReport        # Windows: .\gradlew.bat signingReport
   ```

2. Firebase console → Project settings → your Android app → **Add fingerprint**, then paste the SHA-1.
3. Google Cloud console → APIs & Services → Credentials: check that the Android OAuth client has the same package name and SHA-1.
4. Download the updated `google-services.json`, uninstall the app and run it again.

The web client ID used for the Supabase ID-token exchange comes from `GOOGLE_WEB_CLIENT_ID` in `.env`.

### Google Maps

- Android: `MAPS_API_KEY=...` in `android/local.properties` (gitignored; injected into the manifest by `android/app/build.gradle.kts`)
- iOS: `MAPS_API_KEY = ...` in `ios/Flutter/Secrets.xcconfig` (gitignored; read through the `GMSApiKey` entry in `Info.plist`)

Restrict each key in Google Cloud to the app (package name + SHA-1 on Android, bundle ID on iOS) and to the Maps SDKs.

## 3. Supabase backend

### Link the project and apply migrations

```bash
npm install
npx supabase login
npx supabase link --project-ref <your-project-ref>
npx supabase db push
```

- `20250713000000_initial_schema.sql` creates the `reports` and `favourite_places` tables, PostGIS and their RLS policies, so a fresh project needs nothing created by hand.
- Users can read only their own rows in `reports`. The map reads everyone's reports from the `public_reports` view (`20261203110000_hide_reporter_identity.sql`), which leaves out `user_id` and `filing_location`, so nobody can see who filed a report or where the reporter was standing.
- Many early migrations are superseded trigger experiments. Later migrations drop them; the current trigger is `handle_new_report_for_notification()`, finalised in `20261203100000_fresh_install_fixes.sql`.
- The trigger reads the project URL from a Vault secret. Set it once in the SQL editor:

  ```sql
  select vault.create_secret('https://<your-project-ref>.supabase.co', 'project_url');
  ```

  Without it, reports still save, and the trigger writes a note to `notification_trigger_logs` instead of calling the Edge Function.
- On a project that already ran the older migrations, use `npx supabase db push --include-all` to apply the newly added baseline; every step is guarded.

### Edge Function secrets

`send-proximity-notification` needs a Firebase service account to call FCM HTTP v1:

1. Firebase console → Project settings → **Service accounts** → **Generate new private key**. Keep the JSON file private and never commit it.
2. Base64-encode the JSON. Plain JSON tends to lose its quotes when passed through PowerShell:

   ```powershell
   $json = Get-Content -Raw path\to\service-account.json
   [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json))
   ```

3. Set the secrets:

   ```bash
   npx supabase secrets set FIREBASE_PROJECT_ID="<firebase-project-id>"
   npx supabase secrets set FIREBASE_SERVICE_ACCOUNT_KEY_BASE64="<base64 string>"
   ```

The function finds the project URL and service-role key through `PROJECT_URL` / `SERVICE_ROLE_KEY` if you set them, otherwise through Supabase's built-in `SUPABASE_URL` / `SUPABASE_SERVICE_ROLE_KEY`.

`send-notification-from-app` expects `PROJECT_URL`, `SERVICE_ROLE_KEY` and `FCM_SERVER_KEY`. It uses the legacy FCM API, which Google has retired, so it can't deliver notifications any more.

### Deploy the functions

```bash
npx supabase functions deploy send-proximity-notification --no-verify-jwt
npx supabase functions deploy send-notification-from-app
```

`--no-verify-jwt` lets the database trigger call the function without a user token. It also means anyone who knows the URL can call it.

## 4. Build and run

```bash
flutter clean
flutter run
```

If Gradle tries to build for 32-bit x86, add `--target-platform=android-x64`. In Android Studio, put it under **Run → Edit Configurations → Additional run args**. In VS Code, add it to `args` in `.vscode/launch.json`.
