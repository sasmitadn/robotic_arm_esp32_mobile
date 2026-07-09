pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.11.1" apply false
    // START: FlutterFire Configuration
    id("com.google.gms.google-services") version("4.3.15") apply false
    // END: FlutterFire Configuration
    id("org.jetbrains.kotlin.android") version "2.2.20" apply false
}

include(":app")

gradle.lifecycle.beforeProject {
    if (this.extensions.findByName("android") != null) {
        val androidExtension = this.extensions.getByName("android")
        if (androidExtension is com.android.build.api.dsl.LibraryExtension) {
            androidExtension.compileSdk = 34
        } else if (androidExtension is com.android.build.api.dsl.ApplicationExtension) {
            androidExtension.compileSdk = 34
        }
    }
}
