# Lori Project: Build and Troubleshooting Guide

This document provides a comprehensive guide to setting up the development environment, building the application, and troubleshooting common issues for the Lori project.

## 1. Project Overview

Lori is a Flutter-based mobile application. This guide focuses on the Android build process.

## 2. System Requirements

- **Flutter SDK**: Version 3.27+ (or as specified in `pubspec.yaml`).
- **Java Development Kit (JDK)**: Version 17.
- **Android Studio**: Latest stable version recommended, for the Android SDK, command-line tools, and emulator.
- **Android NDK**: Version 27.0.12077973. While Gradle can download this automatically, a corrupted installation can cause build failures.

## 3. Emulator Setup

For running the app on a local emulator, it is critical to use an **x86_64** system image.

- In Android Studio, go to `Tools > Device Manager`.
- Create a new virtual device.
- Select a hardware profile (e.g., Pixel 6).
- When selecting a system image, choose one with an **x86_64** ABI. **Do not use a 32-bit x86 image**, as Flutter no longer supports it, and it will cause build failures.

## 4. Building and Running the Application

These are the definitive commands to clean, build, and run the application. They are designed to avoid the common pitfalls discovered during troubleshooting.

### Clean the Project

Always run a full clean before building, especially after changing configurations.

```bash
flutter clean
```

### Build the APK (Debug)

This is the most critical command. Using the `--target-platform=android-x64` flag is **mandatory** to prevent the build system from incorrectly attempting to build for unsupported architectures.

```bash
flutter build apk --debug --target-platform=android-x64
```

### Run the App in an IDE (VS Code / Android Studio)

To ensure the IDE uses the correct build arguments, you need to configure the launch settings.

**For VS Code:**
1.  Create a `.vscode/launch.json` file in the project root.
2.  Add the following configuration:

```json
{
    "version": "0.2.0",
    "configurations": [
        {
            "name": "Flutter (x64)",
            "request": "launch",
            "type": "dart",
            "flutterMode": "debug",
            "args": [
                "--target-platform=android-x64"
            ]
        }
    ]
}
```

**For Android Studio:**
1.  Go to `Run > Edit Configurations...`.
2.  In the `Additional run args` field, add: `--target-platform=android-x64`

## 5. Troubleshooting Guide

This project is sensitive to its build environment. If you encounter errors, follow these steps in order.

### Error: `Could not find io.flutter:x86_profile`

- **Cause**: The build is incorrectly trying to compile for the deprecated 32-bit `x86` architecture.
- **Solution**: You are not using the correct build command. **Always** use the `--target-platform=android-x64` flag when building or running.

### Error: `Unresolved reference: FlutterActivity` or Kotlin compilation errors

- **Cause**: The Android project files (`.gradle`, `.idea`, etc.) have become corrupted or are out of sync with the Flutter project.
- **Solution**: Regenerate the native project files. This is a safe operation that preserves your source code.

  ```bash
  flutter create .
  ```

### Error: `Both settings.gradle and settings.gradle.kts exist`

- **Cause**: The project contains both old (Groovy) and new (Kotlin) Gradle configuration files. The build system is defaulting to the old files, ignoring the correct new ones.
- **Solution**: Manually delete the old, conflicting files from the `android` and `android/app` directories:

  ```powershell
  # In the android/ directory
  del build.gradle
  del settings.gradle

  # In the android/app/ directory
  del build.gradle
  ```

### Error: `NDK ... did not have a source.properties file`

- **Cause**: The Android NDK installation on your machine is corrupted.
- **Solution**: Forcefully delete the corrupted NDK folder. Gradle will automatically download a fresh copy on the next build. The path will be specified in the error message.

  ```powershell
  # Example path from the error log
  Remove-Item -Path "C:\Users\<YourUser>\AppData\Local\Android\Sdk\ndk\27.0.12077973" -Recurse -Force
  ```

### Error: `Couldn't delete ... R.jar` or other file locking issues

- **Cause**: A background Java or Gradle process is locking files in the `build` directory, preventing a clean build.
- **Solution**: Forcefully terminate all Java processes. This is an aggressive but effective solution.

  ```powershell
  taskkill /F /IM java.exe
  ```
