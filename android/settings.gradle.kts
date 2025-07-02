pluginManagement {
    repositories {
        gradlePluginPortal()
        google()
        mavenCentral()
    }
}

// This is necessary for Flutter plugin imports to work
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
    repositories {
        google()
        mavenCentral()
    }
}

include(":app")

// Load Flutter SDK properties
val localPropertiesFile = File(rootProject.projectDir, "local.properties")
val properties = java.util.Properties()

if (localPropertiesFile.exists()) {
    localPropertiesFile.reader(Charsets.UTF_8).use { reader ->
        properties.load(reader)
    }
}

val flutterSdkPath = properties.getProperty("flutter.sdk")
if (flutterSdkPath == null) {
    throw GradleException("Flutter SDK not found. Define location with flutter.sdk in the local.properties file.")
}

// Include the Flutter plugins using the new approach
include(":flutter_plugins")
project(":flutter_plugins").projectDir = File("$flutterSdkPath/packages/flutter_tools/gradle")

// This is the recommended approach for Flutter projects with Gradle 8.x
plugins {
    id("dev.flutter.flutter-gradle-plugin") apply false
}
