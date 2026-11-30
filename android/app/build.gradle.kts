import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firma de release: android/key.properties (fuera de git). Ver docs/PUBLICAR_ANDROID.md.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKey = keystorePropertiesFile.exists()
if (hasReleaseKey) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    // El namespace es interno (paquete Kotlin); el ID público es applicationId.
    namespace = "com.habinson.habinson"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // ID definitivo en Google Play: NO se puede cambiar después de publicar.
        applicationId = "es.jlopez0.habinson"
        minSdk = flutter.minSdkVersion
        // Google Play exige API 36 para apps nuevas desde el 31/08/2026.
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            // No lanza al configurar (debug y `flutter run` no deben romperse con un
            // key.properties incompleto); la validación de campos va en whenReady (solo release).
            if (hasReleaseKey) {
                fun opt(name: String): String? =
                    keystoreProperties.getProperty(name)?.takeIf { it.isNotBlank() }
                opt("keyAlias")?.let { keyAlias = it }
                opt("keyPassword")?.let { keyPassword = it }
                opt("storeFile")?.let { storeFile = file(it) }
                opt("storePassword")?.let { storePassword = it }
            }
        }
    }

    buildTypes {
        release {
            // Release SIEMPRE con la clave de subida. Sin key.properties no hay fallback
            // a debug: la tarea de release falla (ver el bloque taskGraph más abajo).
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

// Falla claro si se compila release sin android/key.properties (los builds debug no se ven afectados).
gradle.taskGraph.whenReady {
    val buildsRelease = allTasks.any {
        it.name.contains("Release", ignoreCase = false) &&
            (it.name.startsWith("bundle") || it.name.startsWith("assemble") || it.name.startsWith("package"))
    }
    if (buildsRelease && !hasReleaseKey) {
        throw GradleException(
            "Falta android/key.properties: no se firma un release con la clave debug. " +
                "Crea la clave de subida y el archivo siguiendo docs/store/FIRMA_AAB.md " +
                "(plantilla: android/key.properties.example)."
        )
    }
    if (buildsRelease && hasReleaseKey) {
        for (name in listOf("keyAlias", "keyPassword", "storeFile", "storePassword")) {
            if (keystoreProperties.getProperty(name).isNullOrBlank()) {
                throw GradleException(
                    "android/key.properties: falta '$name'. Copia android/key.properties.example " +
                        "y rellénalo (ver docs/store/FIRMA_AAB.md)."
                )
            }
        }
        val store = file(keystoreProperties.getProperty("storeFile"))
        if (!store.exists()) {
            throw GradleException("android/key.properties: storeFile no existe: ${store.path}")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}
