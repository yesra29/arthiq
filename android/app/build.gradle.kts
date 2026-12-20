import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val registeredSigning = mutableSetOf<String>()

android {
    namespace = "dev.arthiq.arthiq"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures { buildConfig = true }

    // Release signing keys come from android/key.properties (never committed;
    // see key.properties.example). `play` is the Play upload key for `store`,
    // `personal` is the key for direct-install `full` APKs.
    val keyProps = Properties().apply {
        val f = rootProject.file("key.properties")
        if (f.exists()) FileInputStream(f).use { load(it) }
    }
    fun registerSigning(name: String) {
        if (keyProps.getProperty("$name.storeFile") == null) return
        registeredSigning += name
        signingConfigs.create(name) {
            storeFile = rootProject.file(keyProps.getProperty("$name.storeFile"))
            storePassword = keyProps.getProperty("$name.storePassword")
            keyAlias = keyProps.getProperty("$name.keyAlias")
            keyPassword = keyProps.getProperty("$name.keyPassword")
        }
    }
    registerSigning("play")
    registerSigning("personal")

    flavorDimensions += "distribution"
    // Both flavours contain the same code, manifest and capabilities (notification
    // capture, SMS capture, SMS backfill). They differ only in packaging: the
    // application ID, the version name and which key signs the release.
    productFlavors {
        // Google Play release.
        create("store") { dimension = "distribution" }
        // Direct-install release; installs alongside the Play app.
        create("full") {
            dimension = "distribution"
            applicationIdSuffix = ".full"
            versionNameSuffix = "-full"
        }
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "dev.arthiq.arthiq"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Signing is attached per flavour below, once the flavours exist.
        }
    }

    productFlavors.getByName("store").signingConfig = signingConfigs.findByName("play")
    productFlavors.getByName("full").signingConfig = signingConfigs.findByName("personal")
}

// Only release builds need keys; debug runs (flutter run) must work without them.
val wantsRelease = gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) }

androidComponents {
    onVariants(selector().withBuildType("release")) { variant ->
        val signingName = if (variant.flavorName == "full") "personal" else "play"
        if (wantsRelease && signingName !in registeredSigning) {
            throw GradleException(
                "Release signing for '${variant.flavorName}' needs android/key.properties " +
                    "with $signingName.storeFile, $signingName.storePassword, " +
                    "$signingName.keyAlias and $signingName.keyPassword. " +
                    "See android/key.properties.example."
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Background drain worker, and the coroutines used by Pigeon's Kotlin output.
    implementation("androidx.work:work-runtime:2.10.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.appcompat:appcompat:1.7.0") // local_auth needs an AppCompat theme

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}
