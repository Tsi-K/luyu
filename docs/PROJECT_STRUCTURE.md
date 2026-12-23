# 项目结构与打包说明（lvyu-dev）

本项目原目录名为 `app-dev`，现统一为 **`lvyu-dev`**。根目录本身就是一个完整、可独立拷贝的 Flutter 工程；Git 仓库、版本标签、Android / Windows / Web 工程、课程内容、设计资料与发布说明都在同一个目录里，不依赖父工作区的其它文件。

## 顶层结构

```text
lvyu-dev/
├─ lib/                     Flutter 应用源码（课程、闯关、进度、我的、阿游、设置等）
├─ test/                    单元、组件、布局、内容与发布契约测试
├─ assets/                  随包课程 JSON、示范音、图片、三语字体、内置更新说明与 assets/maps/ 离线地理参考
├─ content/                 内容源（Excel / JSON）、校验报告与内容维护说明
├─ web/                     在线版入口、三语下载页、Web 音频桥与当前产品截图
├─ android/                 Android Gradle 工程（applicationId = my.lvyu.lvyu）
├─ windows/                 Windows runner 与 Inno Setup 安装脚本
├─ ios/                     Flutter 生成的 iOS 工程壳
├─ design/                  设计规范、源素材（SVG/PNG）、最终色值 tokens、design/maps/ 地图数据与示意稿及只读校验脚本；真实截图见 docs/screenshots/
├─ docs/                    发布、架构、内容、设计、更新与项目结构说明
├─ tools/                   内容 / 语音 / 运行时拉取与校验脚本
├─ scripts/
│  ├─ ci_watch.py           CI 进度查询工具
│  └─ package_project.py    本地干净源码包 / Web 离线包打包器
├─ .github/workflows/       CI：检查、测试、三端构建、Release 与 Pages 部署
├─ .vscode/settings.json    使用 ${workspaceFolder} 的可移植 CMake 指向
├─ pubspec.yaml             版本与依赖（当前 0.10.0+54）
├─ pubspec.lock             锁定依赖版本
├─ analysis_options.yaml
├─ README*.md / CHANGELOG.md / LICENSE / MATERIALS.md
├─ .gitignore / .metadata
└─ release/                 本地打包输出（自动生成，不进入源码包）
```

Flutter 的 `lib/`、`test/`、`android/`、`windows/`、`web/` 等标准目录名保持官方约定，不为了“看起来整齐”而移动；这样 `flutter build apk|windows|web`、IDE 与 CI 仍能直接识别工程。已清理的根目录杂物包括旧 `build/`、`.dart_tool/`、`release/luyu-web-v0.1.0.zip`、`_apk.log`、`.idea/`、`lvyu.iml` 与 Python 缓存。

## 随项目保留的本地构建输入

这些是当前工作副本中可打包的必要组成，其中部分被 `.gitignore` 忽略、无法从全新 `git clone` 自动取得：

| 路径 | 用途 |
| --- | --- |
| `windows/ai_runtime/win-x64/` | Windows 端侧 llama.cpp 运行时（DLL 与许可证），构建前也可由 `tools/fetch_ai_runtime.py` 从固定源校验拉取 |
| `android/app/src/main/jniLibs/arm64-v8a/` | Android 端侧 llama.cpp 运行时，构建前也可由 `tools/fetch_ai_android_runtime.py` 拉取 |
| `android/gradlew`、`android/gradlew.bat`、`android/gradle/wrapper/gradle-wrapper.jar` | Android Gradle Wrapper |
| `android/app/lvyu-release.p12` | 仓库既有的 Android 发布 keystore（已在 Git 中跟踪） |
| `android/local.properties` | 本机 Android SDK 路径，仅本工作副本使用，**不会收集到源码包** |

打包脚本会收集上面这些运行时、Gradle Wrapper 与 keystore。之后若在另一台机器上解压，依赖 Gradle Wrapper 与在线 / 缓存中的 Flutter 依赖即可重建；无需重新下载端侧 AI 运行时。

## 一条命令生成干净源码包

在 `lvyu-dev` 根目录执行（只需 Python 3 标准库）：

```bash
python scripts/package_project.py
```

默认生成：

- `release/lvyu-dev-0.10.0-source.zip`：单一顶层目录 `lvyu-dev/`，解压即得到完整工程；
- `release/lvyu-dev-0.10.0-source.zip.sha256`：SHA-256 校验值。

脚本会自检 zip 的 CRC、SHA-256、顶层目录以及 Gradle Wrapper 是否在包内。它自动排除：`.git/`、`.dart_tool/`、`build/`、`release/`、`.idea/`、缓存、日志、`android/local.properties`、iOS / Windows 的 ephemeral 与绝对路径生成文件、Web 自动生成的 service worker。其余源码、文档、图片、课程音频、CI 配置、Android keystore、Gradle Wrapper 与双端 AI 运行时全部保留。

如果要从外层归档目录保存：

```bash
python scripts/package_project.py --output D:/deliveries
```

## 在线版打包

```bash
flutter pub get
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub
flutter build web --release --no-pub
python scripts/package_project.py --web
```

`build/web/` 是可直接静态托管的 Web 产物（入口 `index.html`）。`--web` 额外生成 `release/lvyu-web-0.10.0.zip` 与 `.sha256`，其 zip 根目录直接是 `index.html`、`main.dart.js`、`assets/` 等，与 GitHub Release 的 Web 离线包格式一致。

本地完整三端打包还需要各平台工具链：Windows 需 Visual Studio 2022 C++ 与 Inno Setup，Android 需 Android SDK 与 Java 17，iOS 需 macOS / Xcode。没有本地工具链时，仓库内 `.github/workflows/flutter.yml` 会在推送 tag 后自动构建并发布四个版本化主附件；本地生成的 Web 包和干净源码包见 `release/`。

## 核对清单

- 根目录必须叫 `lvyu-dev/`，仓库仍以该目录为 Git 根（不是再嵌套子目录）。
- 项目内文档、工具探针、IDE 配置不再出现旧目录名 `app-dev`。
- `pubspec.yaml` 版本为 `0.10.0+54`；源码包内保留相同版本和 `pubspec.lock`。
- 归档解压后先执行 `flutter pub get` 再构建；`.dart_tool` 内是绝对路径，因此不打进源码包。
