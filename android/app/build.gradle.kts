plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.scolairesparcours.gestparc"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.scolairesparcours.gestparc"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    // Deux applications à partir du même code :
    // flutter build apk --release --flavor eleve   → GEST'PARC Élèves
    // flutter build apk --release --flavor parent  → GEST'PARC Parents
    flavorDimensions += "application"
    productFlavors {
        create("eleve") {
            dimension = "application"
            applicationIdSuffix = ".eleves"
            resValue("string", "app_name", "GEST\\'PARC Élèves")
        }
        create("parent") {
            dimension = "application"
            applicationIdSuffix = ".parents"
            resValue("string", "app_name", "GEST\\'PARC Parents")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

configurations.all {
    resolutionStrategy.eachDependency {
        if (requested.group == "androidx.browser" && requested.name == "browser") {
            useVersion("1.8.0")
        }
        if (requested.group == "androidx.core" && (requested.name == "core" || requested.name == "core-ktx")) {
            useVersion("1.13.1")
        }
    }
}
