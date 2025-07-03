allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

subprojects {
    when (project.name) {
        "flutter_plugin_android_lifecycle", "url_launcher_android" -> {
            project.tasks.withType<Test>().configureEach {
                enabled = false
            }
        }
        "shared_preferences_android" -> {
            afterEvaluate {
                val androidExtension = project.extensions.findByType(com.android.build.api.dsl.CommonExtension::class.java)
                androidExtension?.lint?.abortOnError = false
            }
        }
    }
}
