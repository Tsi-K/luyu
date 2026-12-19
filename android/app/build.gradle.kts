plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "my.luyu.luyu"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // 端侧大模型的 Android CPU 后端是独立 .so 插件；legacy packaging 会在安装时
    // 解压 jniLibs 到 nativeLibraryDir，ggml 才能按目录扫描并 dlopen 最佳后端。
    // AGP 9 禁止在清单中显式写 android:extractNativeLibs="true"，必须用这里的 DSL。
    packaging {
        jniLibs {
            useLegacyPackaging = true
            // 官方运行时库已去除调试符号并逐一钉死 SHA-256；禁止 AGP/NDK 的
            // strip 任务改写 .so，否则 APK 内容摘要和运行时校验清单会对不上。
            keepDebugSymbols += "**/*.so"
        }
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "my.luyu.luyu"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        // Android 的 versionName 必须与 GitHub Release 标签版本逐字一致：
        // 旧版原生安装器会比较 archive.versionName 与 release.version。pubspec
        // 只支持三段版本，所以四段热修版本用 luyu.versionName 覆盖，避免
        // 0.8.5.2 的 APK 仍报 0.8.5 而被原生安装器拒绝。未配置时退回 Flutter 值。
        val fullVersionName: String? =
            (project.findProperty("luyu.versionName") as String?)
                ?.trim()
                ?.takeIf { it.isNotEmpty() }
        versionName = fullVersionName ?: flutter.versionName
    }

    signingConfigs {
        create("release") {
            // 固定签名：CI 每次构建用同一份 keystore，才能覆盖安装。
            // 演示项目把 keystore 一起放进仓库；正式项目请改用 Secrets 注入。
            storeFile = file("luyu-release.p12")
            storeType = "PKCS12"
            storePassword = "luyu-release-2026"
            keyAlias = "luyu"
            keyPassword = "luyu-release-2026"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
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
    // FileProvider：应用内更新把下载到 cache/updates 的 APK 以 content:// 临时授权给系统安装器。
    implementation("androidx.core:core:1.13.1")
}
