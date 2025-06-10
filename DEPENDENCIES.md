# Project Dependencies

## App Module (app/build.gradle.kts)

### Plugins
- com.android.application
- org.jetbrains.kotlin.android

### Dependencies
- implementation(libs.androidx.core.ktx)
- implementation(libs.androidx.lifecycle.runtime.ktx)
- implementation("androidx.lifecycle:lifecycle-viewmodel-ktx:2.6.1")
- implementation(libs.androidx.activity.compose)
- implementation(libs.androidx.activity.ktx)
- implementation(platform(libs.androidx.compose.bom))
- implementation(libs.androidx.ui)
- implementation(libs.androidx.ui.graphics)
- implementation(libs.androidx.ui.tooling.preview)
- implementation(libs.androidx.material3)
- implementation(libs.androidx.foundation)

### Test Dependencies
- testImplementation(libs.junit)
- androidTestImplementation(libs.androidx.junit)
- androidTestImplementation(libs.androidx.espresso.core)
- androidTestImplementation(platform(libs.androidx.compose.bom))
- androidTestImplementation(libs.androidx.ui.test.junit4)

### Debug Dependencies
- debugImplementation(libs.androidx.ui.tooling)
- debugImplementation(libs.androidx.ui.test.manifest)
