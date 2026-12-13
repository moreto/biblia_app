import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// dados da chave de upload (veja signingConfigs)
val chaveUpload = rootProject.file("key.properties")
val propriedadesChave = Properties().apply {
    if (chaveUpload.exists()) chaveUpload.inputStream().use { load(it) }
}
// só assina com ela se o key.properties existir e apontar para um .jks que existe
val temChaveUpload = propriedadesChave.getProperty("storeFile")?.let { file(it).exists() } ?: false

android {
    namespace = "br.com.moreto.revelata.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Desugaring: exigido pelo flutter_local_notifications (lembrete diário de leitura).
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "br.com.moreto.revelata.app"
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

    // chave de upload do Google Play: android/key.properties (fora do git) com storePassword, keyPassword, keyAlias e
    // storeFile (caminho do .jks, absoluto ou relativo a android/app). Sem o arquivo ou sem o .jks, o release é assinado
    // com a chave de debug (só serve para `flutter run --release`; o Play recusa).
    signingConfigs {
        if (temChaveUpload) {
            create("release") {
                keyAlias = propriedadesChave.getProperty("keyAlias")
                keyPassword = propriedadesChave.getProperty("keyPassword")
                storeFile = file(propriedadesChave.getProperty("storeFile"))
                storePassword = propriedadesChave.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (temChaveUpload) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // tema AppCompat da LaunchTheme (o pedido da biometria do local_auth precisa dele)
    implementation("androidx.appcompat:appcompat:1.7.1")
}
