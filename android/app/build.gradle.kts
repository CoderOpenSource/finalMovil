plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    // 👇 Necesario para leer google-services.json
    id("com.google.gms.google-services")
}

android {
    namespace = "com.example.sistema_creditos_app"

    // Compila contra 36 (geolocator/url_launcher/webview/etc. lo requieren)
    compileSdk = 36

    defaultConfig {
        applicationId = "com.example.sistema_creditos_app"

        // Requerido por ar_flutter_plugin_2 (Android 9+)
        minSdk = 28

        // Objetivo también a 36
        targetSdk = 36

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }

    buildTypes {
    release {
        signingConfig = signingConfigs.getByName("debug")

        // 👇 Apagamos R8 / minify en release
        isMinifyEnabled = false
        isShrinkResources = false
    }
}

}

flutter {
    source = "../.."
}

dependencies {
    implementation("androidx.appcompat:appcompat:1.7.0")
    implementation("com.google.android.material:material:1.12.0")
    implementation("androidx.core:core-ktx:1.13.1")
    // ARCore lo arrastra el plugin; no lo agregues manualmente.

    // 👇 Firebase usando BOM (mantiene versiones compatibles entre sí)
    implementation(platform("com.google.firebase:firebase-bom:33.5.1"))

    // Básicos recomendados
    implementation("com.google.firebase:firebase-analytics-ktx")

    // FCM (notificaciones push)
    implementation("com.google.firebase:firebase-messaging-ktx")
}
