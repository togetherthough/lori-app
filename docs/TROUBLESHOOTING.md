# Troubleshooting

Fixes for problems that came up while building and running Lori. For notification problems, see [NOTIFICATIONS.md](NOTIFICATIONS.md#debugging).

## Build

### `Could not find io.flutter:x86_profile`

The build is targeting 32-bit x86, which Flutter no longer supports. Build or run with `--target-platform=android-x64`, and use an x86_64 emulator image.

### `Unresolved reference: FlutterActivity` or other Kotlin errors

The native Android project files are out of sync. Regenerate them without touching your Dart code:

```bash
flutter create .
```

### `Both settings.gradle and settings.gradle.kts exist`

Delete the old Groovy files and keep the `.kts` ones: `android/build.gradle`, `android/settings.gradle` and `android/app/build.gradle`.

### `NDK ... did not have a source.properties file`

The NDK install is corrupted. Delete the folder named in the error (for example `%LOCALAPPDATA%\Android\Sdk\ndk\27.0.12077973`). Gradle downloads a fresh copy on the next build.

### `Couldn't delete ... R.jar` or other locked files

A background Java/Gradle process is holding files in `build/`. Stop it and build again:

```powershell
taskkill /F /IM java.exe
```

### Errors like `Type 'T' is not present` while configuring Gradle

The Android Gradle Plugin, Kotlin plugin and Gradle wrapper versions don't match. A known working pair in `android/settings.gradle.kts`:

```kotlin
id("com.android.application") version "8.6.0" apply false
id("org.jetbrains.kotlin.android") version "2.0.0" apply false
```

### Build blocked by tests or lint in third-party plugins

`android/build.gradle.kts` disables unit tests for `flutter_plugin_android_lifecycle` and `url_launcher_android`, and turns off lint `abortOnError` for `shared_preferences_android`. Keep that block if you regenerate the file.

## Running

### `flutter run` hangs after building

The APK builds, but the app never launches. Restart ADB:

```bash
adb kill-server
adb start-server
```

If that doesn't help, cold-boot the emulator with its data wiped:

```bash
emulator -list-avds
adb -s emulator-5554 emu kill
emulator -avd <avd-name> -wipe-data
```

### App installation fails (`ADB exited with exit code 1`, `Can't find service: package`)

The emulator's system image is corrupted. Wipe it as above.

### App freezes on start ("Lori isn't responding")

This happens when heavy work runs on the UI thread. Providers such as `LocationProvider` do their location lookups and data loading in an async `init()` method called after the first frame (`WidgetsBinding.instance.addPostFrameCallback`), not in their constructors. Keep new providers the same way.

### Google sign-in shows a white web form instead of the account picker

The app's SHA-1 fingerprint is missing in Firebase. See [SETUP.md → Google sign-in](SETUP.md#google-sign-in).
