plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "dev.macontrol"
    compileSdk = 36
    defaultConfig {
        applicationId = "dev.macontrol"
        // Android 11: "All files access", `StorageManager.ACTION_CLEAR_APP_CACHE` and package visibility all start there.
        minSdk = 30
        targetSdk = 36
        versionCode = 3
        versionName = "0.5.0"
    }
    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
        }
    }
    buildFeatures {
        compose = true
        buildConfig = true
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    // `org.json` and `Log` of the real Android are not on the test's class path.
    testOptions { unitTests.isReturnDefaultValues = true }
}

dependencies {
    // Android's own libraries only, like the Mac app uses only Apple's.
    implementation(platform("androidx.compose:compose-bom:2025.10.01"))
    implementation("androidx.compose.material3:material3")
    implementation("androidx.activity:activity-compose:1.11.0")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20250517")
}
