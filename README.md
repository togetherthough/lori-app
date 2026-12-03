# Lori

Lori is a Flutter safety-reporting app. People report suspicious activity or emergencies on a map, and anyone who has saved a place nearby gets a push notification.

The backend is Supabase (Postgres + PostGIS, Auth, Edge Functions), with Firebase Cloud Messaging for push notifications and Google Maps for the map and place search.

## Features

- **Sign in** with email and password or with Google (Supabase Auth).
- **Report suspicious activity**: pick one or more categories (for example *Suspicious Person*, *Being Followed*, *Gunshots*), set when it happened, describe it and mark the location on the map or find it with place search.
- **Report an emergency**: choose the type, your role (witness, victim, involved) and the agency to alert (police, fire department, city services), with a shortcut to call emergency services.
- **Map of reports** around you.
- **Favourite places**: save places you care about and get notified when a report is filed within 50 km of one of them.
- **Account area**: your past reports, received notifications and settings.

## How it works

```
Flutter app ── inserts report ──▶ Supabase Postgres (reports)
     │                                  │ AFTER INSERT trigger (pg_net)
     │ invokes                          ▼
     └──────────────▶ Supabase Edge Functions ──▶ FCM HTTP v1 ──▶ devices
                      (find favourite places within the radius,
                       look up their owners' FCM tokens)
```

Each user's FCM token is stored in the `profiles` table when they sign in. When a report is inserted, a database trigger calls the `send-proximity-notification` Edge Function, which measures the distance to every favourite place and sends a notification to the owners of the ones in range.

## Tech stack

| Area | Technology |
|---|---|
| App | Flutter / Dart 3, Provider, go_router |
| Maps | google_maps_flutter, Google Places SDK, geolocator, geocoding |
| Auth & data | supabase_flutter, google_sign_in |
| Push | firebase_messaging, flutter_local_notifications |
| Backend | Supabase Postgres + PostGIS, pg_net, Edge Functions (Deno / TypeScript) |

## Project structure

```
lib/
  main.dart                  entry point: loads .env, starts Firebase and Supabase, sets up routing
  app/
    core/                    service locator (dependency wiring)
    data/                    Supabase repositories and services
    domain/                  models and repository interfaces
    presentation/            screens (auth, home, report, account), providers, widgets, theme
    services/                notification_service.dart (FCM + local notifications)
supabase/
  migrations/                database schema history
  functions/
    send-proximity-notification/   called by the database trigger; sends via FCM HTTP v1
    send-notification-from-app/    called by the app after a report is submitted
docs/                        setup, notifications and troubleshooting guides
android/  ios/  web/  ...    platform projects
```

## Getting started

### Prerequisites

- Flutter SDK 3.27 or newer (Dart 3)
- JDK 17 and Android Studio with the Android SDK (NDK 27.0.12077973)
- Node.js, for the Supabase CLI (`npx supabase`)
- A Supabase project, a Firebase project and a Google Cloud API key with the Maps SDKs and Places API enabled

### 1. Install dependencies

```bash
git clone <this-repo-url> lori
cd lori
flutter pub get
npm install
```

### 2. Create your `.env`

The build fails without this file, because it is bundled as an asset. Copy the template and fill it in:

```bash
cp .env.example .env        # Windows PowerShell: Copy-Item .env.example .env
```



| Variable | Where to find it |
|---|---|
| `SUPABASE_URL` | Supabase dashboard → Project Settings → API |
| `SUPABASE_ANON_KEY` | Same page: the **anon / publishable** key |
| `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID` | Firebase console → Project settings → Your apps (Android app) |
| `PLACES_API_KEY` | Google Cloud console → APIs & Services → Credentials |
| `GOOGLE_WEB_CLIENT_ID` | Google Cloud console → APIs & Services → Credentials (the "Web client" OAuth ID) |

> `.env` is bundled into the app as an asset, so anyone can extract it from the APK. Only put client-side keys in it, **never** the Supabase secret / service-role key.

### 3. Firebase and Google Maps

- Firebase is initialised from the `FIREBASE_*` values in `.env`, so no generated config files are needed to build. `google-services.json` in `android/app/` is optional; the Google Services Gradle plugin is applied only when it is present.
- Put your Maps keys in gitignored local files: `MAPS_API_KEY=...` in `android/local.properties` (Android; Flutter creates this file on the first `flutter pub get`) and `MAPS_API_KEY = ...` in `ios/Flutter/Secrets.xcconfig` (iOS). The same iOS file also needs `GOOGLE_REVERSED_CLIENT_ID = ...` for Google sign-in. Without a Maps key the app still runs, but the map stays blank.
- For Google sign-in on Android, add your debug SHA-1 (`cd android && ./gradlew signingReport`) to the Android app in the Firebase console. Email and password sign-in works without this.
- On iOS, use the values of your Firebase **iOS** app in `.env` (`FIREBASE_APP_ID` and `FIREBASE_API_KEY` differ per platform).

### 4. Supabase backend

```bash
npx supabase login
npx supabase link --project-ref <your-project-ref>
npx supabase db push
```

The migrations create the whole schema on a brand-new project (tables, PostGIS, Row Level Security, the profile and notification triggers).

Then tell the notification trigger where your project lives. In the Supabase SQL editor, run once:

```sql
select vault.create_secret('https://<your-project-ref>.supabase.co', 'project_url');
```

Push notifications also need the Edge Function and its secrets:

```bash
npx supabase secrets set FIREBASE_PROJECT_ID="<firebase-project-id>"
npx supabase secrets set FIREBASE_SERVICE_ACCOUNT_KEY_BASE64="<base64 of the service-account JSON>"

npx supabase functions deploy send-proximity-notification --no-verify-jwt
npx supabase functions deploy send-notification-from-app
```

Notes:

- Sign-up with email needs the Email provider enabled (Supabase dashboard → Authentication → Providers). For quick local testing you can turn off **Confirm email** there.
- Already have a project that was set up before the baseline migration existed? Run `npx supabase db push --include-all`. Every older migration is guarded, so this only adds what is missing.
- `send-notification-from-app` relies on the legacy FCM server-key API, which Google has retired. Notifications are delivered by `send-proximity-notification`, which uses FCM HTTP v1.

### 5. Run

```bash
flutter run
```

If a required `.env` value is missing, the app opens a screen that lists what to fill in instead of crashing.

On an Android emulator, use an **x86_64** system image. If the build tries to target 32-bit x86, run with `--target-platform=android-x64`.

## Documentation

- [docs/SETUP.md](docs/SETUP.md): full environment, Firebase, Google sign-in, Maps and Supabase setup
- [docs/NOTIFICATIONS.md](docs/NOTIFICATIONS.md): how proximity notifications work, plus testing and debugging
- [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md): build and emulator problems and their fixes

## Security

- Reporters stay anonymous to other users: the map reads from the `public_reports` view, which hides who filed each report and where they were when they filed it. Users can read their own full reports only.
- The Firebase config, Google Maps keys and the Supabase anon key ship inside the app and are public by design. They're protected by Row Level Security, Firebase rules and API-key restrictions (limit the Maps keys to this app's package name / bundle ID and to the Maps SDKs).
- Keep the Supabase secret key out of the code: set it with `npx supabase secrets set` and read it inside Edge Functions only.

## Platform support

Android is the primary target. iOS is configured with Firebase and Google Maps. Web, Windows, Linux and macOS builds aren't set up for Firebase.

## License

No license has been chosen yet, so all rights are reserved by default. Add a `LICENSE` file to open-source the project.
