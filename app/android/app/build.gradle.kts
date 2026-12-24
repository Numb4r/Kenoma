import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// A chave de release fica FORA do repositório (docs/assinatura.md). O caminho do key.properties vem de
// KENOMA_KEY_PROPERTIES ou, sem ele, de ~/.kenoma-signing/key.properties. Sem o arquivo, a release cai na
// chave de debug, só para o build de desenvolvimento não quebrar: nunca distribua esse APK.
val keyPropsFile = file(System.getenv("KENOMA_KEY_PROPERTIES") ?: "${System.getProperty("user.home")}/.kenoma-signing/key.properties")
val keyProps = Properties().apply { if (keyPropsFile.exists()) keyPropsFile.inputStream().use { load(it) } }

android {
    namespace = "com.numb4r.kenoma"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // As notificações locais agendadas usam APIs de java.time: o desugaring as leva a versões antigas do Android.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.numb4r.kenoma"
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

    signingConfigs {
        if (keyPropsFile.exists()) {
            create("release") {
                storeFile = file(keyProps.getProperty("storeFile"))
                storePassword = keyProps.getProperty("storePassword")
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
            }
        }
    }

    // 1.0: para quem é a build (core/features.dart, `kOwnerBuild`). `dono` traz o debug, o laboratório e São Paulo; `amigos` sai sem
    // nada disso e baixa o mapa de Campinas; `campinas` é a dos amigos com esse mapa embutido. O id e a chave são os mesmos.
    flavorDimensions += "publico"
    productFlavors {
        create("dono") { dimension = "publico" }
        create("amigos") { dimension = "publico" }
        create("campinas") { dimension = "publico" }
    }
    sourceSets {
        getByName("campinas") { java.srcDir("src/amigos/kotlin") }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
        // 0.22.0: a build de profile (medida de desempenho no celular) sai com a mesma chave da release, para instalar por
        // cima dela sem apagar o save dos amigos.
        maybeCreate("profile").apply {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

flutter {
    source = "../.."
}

// 0.26.0: os pacotes de região (app/assets/regions/*.bin) não moram no git: vêm da GitHub Release `regioes-dev`, conferidos
// pela lista scripts/regioes.sha256. O build roda o script antes de empacotar; com tudo no disco e o SHA certo, só confere.
val baixarRegioes = tasks.register<Exec>("baixarRegioes") {
    workingDir = rootProject.file("../..")
    commandLine("bash", "scripts/baixar_regioes.sh")
}
tasks.matching { it.name == "preBuild" }.configureEach { dependsOn(baixarRegioes) }

// 0.26.2: as folhas de arte das criaturas (uma por família) saem das pastas de assets/art/creatures/ antes de empacotar;
// com a fonte igual (o SHA-256 no JSON da folha), o script só confere.
val folhasCriaturas = tasks.register<Exec>("folhasCriaturas") {
    workingDir = rootProject.file("../..")
    commandLine("python3", "scripts/pack_creature_atlas.py")
}
tasks.matching { it.name == "preBuild" }.configureEach { dependsOn(folhasCriaturas) }
