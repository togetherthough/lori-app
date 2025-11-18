# Lori App Troubleshooting Guide

This document provides solutions to common issues encountered during the development and execution of the Lori app.

## Issue 1: `flutter run` hangs or gets stuck

### Symptoms
- The `flutter run` command stops progressing, often after messages like `executing: C:\Users\<user>\AppData\Local\Android\Sdk\platform-tools\adb.exe -s emulator-5554 shell am force-stop com.example.lori`.
- The build may complete successfully (`√ Built build\app\outputs\flutter-apk\app-debug.apk`), but the app never launches on the emulator, and the `flutter` command doesn't proceed to the "Syncing files to device" step.

### Solution A: Restart the Android Debug Bridge (ADB)

ADB connection issues are a common cause. Restarting the ADB server can resolve them.

1.  **Kill the ADB server:**
    ```sh
    adb kill-server
    ```
2.  **Restart the ADB server:**
    ```sh
    adb start-server
    ```
3.  Try running the app again with `flutter run`.

### Solution B: Cold Boot the Emulator

If restarting ADB doesn't work, the emulator's state might be corrupted. A cold boot with wiped data will reset it.

1.  **Find your emulator's name (AVD name):**
    ```sh
    emulator -list-avds
    ```
    *(Note: You may need to provide the full path to `emulator.exe`)*

2.  **Shut down the running emulator:**
    ```sh
    adb -s emulator-5554 emu kill
    ```
    *(Note: `emulator-5554` is the default ID for the first running emulator. Yours might be different.)*

3.  **Launch the emulator with the `-wipe-data` flag:**
    ```sh
    emulator -avd <Your_AVD_Name> -wipe-data
    ```
    Replace `<Your_AVD_Name>` with the name you found in step 1.

4.  Once the emulator has fully booted, try `flutter run` again.

## Issue 2: App launches but is unresponsive (ANR)

### Symptoms
- The app launches but freezes immediately.
- The Android system shows a "Lori is not responding" dialog.
- The `flutter run` logs show messages like `I/Choreographer: Skipped XXX frames! The application may be doing too much work on its main thread.`

### Cause
This happens when time-consuming operations (like network requests, database access, or heavy computations) are performed on the main UI thread, blocking it from rendering frames. In this project, this was caused by fetching the device's location and loading data in the `LocationProvider`'s constructor.

### Solution: Asynchronous Initialization

The fix is to move all long-running tasks out of constructors and into an asynchronous `init()` method that is called after the UI has been built.

1.  **Refactor the Provider (`LocationProvider`):**
    - Create a new `Future<void> init() async` method.
    - Move all heavy initialization code (e.g., `getCurrentLocation()`, `loadSuspiciousReports()`) from the provider's constructor into the new `init()` method.

2.  **Call `init()` from the UI:**
    - In the `initState()` method of the main screen's `StatefulWidget` (e.g., `_HomeScreenState`), call the provider's `init()` method.
    - It's best practice to wrap this call in `WidgetsBinding.instance.addPostFrameCallback` to ensure it runs after the first frame has been rendered.

    **Example (`home_screen.dart`):**
    ```dart
    @override
    void initState() {
      super.initState();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Use listen: false to avoid rebuilding during initialization.
        final locationProvider = Provider.of<LocationProvider>(context, listen: false);
        locationProvider.init();
      });
    }
    ```
