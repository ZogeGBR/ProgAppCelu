import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firma de la versión para publicar. Los datos de la llave van en
// android/key.properties, que NO se sube al repositorio (ver
// docs/PUBLICACION.md). Sin ese archivo se firma con la llave de debug, así
// cualquiera del grupo puede compilar igual.
val propiedadesFirma = Properties()
val archivoFirma = rootProject.file("key.properties")
if (archivoFirma.exists()) {
    propiedadesFirma.load(FileInputStream(archivoFirma))
}

// Lo que se pasó con --dart-define / --dart-define-from-file. Flutter se lo
// entrega a Gradle en la propiedad "dart-defines" (cada uno en base64).
val dartDefines: Map<String, String> =
    (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.filter { it.isNotBlank() }
        ?.map { String(java.util.Base64.getDecoder().decode(it)) }
        ?.mapNotNull { definicion ->
            val partes = definicion.split("=", limit = 2)
            if (partes.size == 2) partes[0] to partes[1] else null
        }
        ?.toMap()
        ?: emptyMap()

// http sin cifrar solo para un backend http (la PC en el mismo Wi-Fi).
// La demo y el servidor publicado (https) no lo necesitan.
val permitirHttp = dartDefines["URL_BACKEND"]?.startsWith("http://") ?: false

android {
    namespace = "com.freshmarket.freshmarket_app"
    // 37 o más: lo exige flutter_local_notifications 23 (notificaciones).
    // Solo cambia contra qué API se compila; los celulares que la pueden
    // instalar los decide minSdk.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications usa fechas de Java 8 que los Android
        // viejos no traen: el "desugaring" las agrega al compilar.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // Identificador único en Play Store (no se puede cambiar después de
        // publicar).
        applicationId = "com.freshmarket.freshmarket_app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["permitirHttp"] = permitirHttp.toString()
    }

    signingConfigs {
        create("release") {
            keyAlias = propiedadesFirma["keyAlias"] as String?
            keyPassword = propiedadesFirma["keyPassword"] as String?
            storeFile = (propiedadesFirma["storeFile"] as String?)?.let { file(it) }
            storePassword = propiedadesFirma["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            signingConfig = if (archivoFirma.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            // Reglas propias para R8 (ver proguard-rules.pro).
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

// ML Kit (leer la foto del producto) trae una versión vieja de firebase-iid
// que choca con la que ya incluye firebase-messaging ("Duplicate class
// com.google.firebase.iid.FirebaseInstanceIdReceiver"). Se excluye la vieja:
// firebase-messaging ya tiene esa clase, así que no se pierde nada.
configurations.all {
    exclude(group = "com.google.firebase", module = "firebase-iid")
}

// Notificaciones push: el archivo google-services.json se baja de la consola
// de Firebase (ver docs/NOTIFICACIONES.md). Sin él la app compila igual y
// funciona sin push, así nadie del grupo queda trabado por no tenerlo.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}
