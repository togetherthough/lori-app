// Top-level build file where you can add configuration options common to all sub-projects/modules.
// This file is used for general project configuration in a Flutter app with Android support

buildscript {
    repositories {
        google()
        mavenCentral()
    }
    // Add dependencies if needed - usually they're handled in android/build.gradle
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

plugins {
    // Don't need to explicitly include anything here for Flutter apps
    // Handled by flutter build system
}

tasks.register("clean", Delete::class) {
    delete(rootProject.buildDir)
}