rootProject.name = "lori"

// Enable core Gradle features
enableFeaturePreview("TYPESAFE_PROJECT_ACCESSORS")

// Flutter project structure setup
include(":app")

// Set repository settings for all projects
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_PROJECT)
    repositories {
        google()
        mavenCentral()
    }
}

// Plugin management configuration
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}