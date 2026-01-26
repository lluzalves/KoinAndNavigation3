import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.kotlin.serialization)
    alias(libs.plugins.ksp)
}

ksp {
    arg("KOIN_CONFIG_CHECK", "true")
    arg("KOIN_LOG_TIMES", "true")
}

android {
    namespace = "com.danielluz.koinandnavigation"
    compileSdk {
        version = release(36)
    }

    defaultConfig {
        applicationId = "com.danielluz.koinandnavigation"
        minSdk = 24
        targetSdk = 36
        versionCode = 1
        versionName = "1.0"

        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    sourceSets{
        getByName("debug"){
            java.srcDir("build/generated/ksp/main/kotlin")
        }
        getByName("release"){
            java.srcDir("build/generated/ksp/main/kotlin")
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }
    kotlin {
        compilerOptions {
            jvmTarget = JvmTarget.JVM_11
        }
    }
    buildFeatures {
        compose = true
    }
}

dependencies {
    implementation(libs.transportation.consumer)
    dependencies {
        // Android Core & Lifecycle
        implementation(libs.androidx.core.ktx)
        implementation(libs.androidx.lifecycle.runtime)
        implementation(libs.androidx.activity.compose)
        implementation(libs.androidx.lifecycle.viewmodel.navigation3)

        // Compose Stack
        implementation(platform(libs.androidx.compose.bom))
        implementation(libs.androidx.ui.tooling)
        implementation(libs.androidx.ui.tooling.preview)
        implementation(libs.androidx.ui)
        implementation(libs.androidx.ui.graphics)
        implementation(libs.androidx.material3)
        implementation(libs.androidx.material.icons)

        // Bundles (Koin, Ktor, Navigation)
        implementation(libs.bundles.koin)
        implementation(libs.bundles.navigation3)
        implementation(libs.bundles.ktor)

        // KSP Compiler
        ksp(libs.koin.ksp.compiler)

        // Testing
        testImplementation(libs.bundles.unit.testing)
        androidTestImplementation(platform(libs.androidx.compose.bom))
        androidTestImplementation(libs.bundles.integration.testing)

    }
}