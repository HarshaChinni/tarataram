group = "com.tarataram.offline_dictation"
version = "0.1.0"

plugins {
    id("com.android.library")
}

android {
    namespace = "com.tarataram.offline_dictation"
    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        minSdk = 26
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}
