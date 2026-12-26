import java.util.Properties

buildscript {
    dependencies {
        // The compiler that goes with the Compose plugin of settings.gradle.kts.
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:2.4.0")
    }
}

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
}

// The version of the phone's app ("1.2.3+4").
val pubspecVersion = file("../pubspec.yaml").readLines()
    .first { it.startsWith("version:") }.substringAfter(":").trim()
val buildNumber = (findProperty("buildNumber") as String?)?.toInt()
    ?: pubspecVersion.substringAfter("+").toInt()

// Signed like the phone's app, or the two could not talk to each other:
// see android/app/build.gradle.kts.
val keystoreFile = file("../android/key.properties")
val keystore = Properties().apply {
    if (keystoreFile.exists()) {
        keystoreFile.inputStream().use { load(it) }
    }
}

android {
    namespace = "com.lumifx.lumifx.wear"
    compileSdk = 36

    defaultConfig {
        // The same as the phone's: one app on Google Play, and the watch and
        // the phone find each other by it.
        applicationId = "com.lumifx.lumifx"
        minSdk = 28
        targetSdk = 36
        // Google Play wants a different code for each package of an app.
        versionCode = 1_000_000 + buildNumber
        versionName = pubspecVersion.substringBefore("+")
    }

    signingConfigs {
        create("release") {
            if (keystoreFile.exists()) {
                fun required(name: String): String =
                    requireNotNull(keystore.getProperty(name)) {
                        "android/key.properties is missing '$name'"
                    }
                storeFile = file("../android").resolve(required("storeFile"))
                storePassword = required("storePassword")
                keyAlias = required("keyAlias")
                keyPassword = required("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
            signingConfig =
                signingConfigs.getByName(if (keystoreFile.exists()) "release" else "debug")
        }
    }

    buildFeatures {
        compose = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    testOptions {
        unitTests.isIncludeAndroidResources = true
    }
}

// The Android the tests run on. Robolectric would download it in the middle
// of a test and fail at the first hiccup; Gradle tries again and keeps it.
// Its version goes with Robolectric's and with the sdk in WatchAppTest.
val testAndroid: Configuration by configurations.creating { isTransitive = false }
val testAndroidFiles = tasks.register<Sync>("testAndroidFiles") {
    from(testAndroid)
    into(layout.buildDirectory.dir("test-android"))
}
tasks.withType<Test>().configureEach {
    dependsOn(testAndroidFiles)
    systemProperty("robolectric.offline", "true")
    systemProperty(
        "robolectric.dependency.dir",
        layout.buildDirectory.dir("test-android").get().asFile.path,
    )
}

dependencies {
    testAndroid("org.robolectric:android-all-instrumented:14-robolectric-10818077-i7")

    implementation("androidx.activity:activity-compose:1.12.4")
    implementation("androidx.wear.compose:compose-material3:1.5.6")
    implementation("androidx.wear.compose:compose-foundation:1.5.6")
    implementation("androidx.wear:wear-remote-interactions:1.1.0")
    implementation("com.google.android.gms:play-services-wearable:19.0.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-play-services:1.10.2")

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.16")
    testImplementation("androidx.compose.ui:ui-test-junit4:1.9.2")
    debugImplementation("androidx.compose.ui:ui-test-manifest:1.9.2")
}
