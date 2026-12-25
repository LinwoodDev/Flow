---
title: "自行构建"
---

1. 安装 Git 和 `app/pubspec.yaml` 中指定版本的 Flutter。
2. 克隆代码仓库并进入 `app` 目录。
3. 使用 Flutter 编译应用。
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. 编译后的文件位于 `app/build/` 中。

## 离线构建

共用的打包工具将联网准备依赖和使用本地依赖构建分为两个步骤。 在仓库根目录运行以下命令。

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

安装指定版本的 Flutter SDK 和目标平台的原生工具。

| `--platform` | 构建主机 | 其他要求 | `app/build/` 下的输出 |
| --- | --- | --- | --- |
| `android` | Linux、Windows 或 macOS | Java 和已接受许可协议的 Android SDK | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake、Ninja、Clang 以及 GTK、libsecret 和 libjsoncpp 的开发库 | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Visual Studio 中用于构建 Flutter 桌面应用的工具，包括 ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode 和项目所用的 Apple 平台依赖管理工具 | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode 和项目所用的 Apple 平台依赖管理工具 | `ios/iphoneos/Runner.app`（未签名） |
| `web` | Linux、Windows 或 macOS | Flutter 的 Web 工具链 | `web/`，包含生成的离线服务工作线程（Service Worker） |

省略 `--platform` 时，默认使用主机操作系统。 构建变体默认为 `production`。构建每夜版时请使用 `--flavor nightly`。 构建命令会记住准备阶段指定的变体、架构和额外的 `--dart-define=KEY=VALUE` 值。
更改上述选项、锁文件或构建配置后，需重新执行准备步骤。
构建命令也支持 `--analyze-size` 和 `--code-size-directory`。

Android 版默认包含 ARMv7、ARM64 和 x86_64。 使用 `--target-platform android-arm64` 可缩小构建产物的体积。 Linux 和 Windows 默认使用主机架构。Linux 还允许显式指定与主机匹配的目标，例如 `--target-platform linux-arm64`。 macOS 同时准备 Intel 和 Apple 芯片两个目标。iOS 面向 ARM64 设备构建，不进行代码签名。

依赖保存在 `.offline-build/<platform>` 中，包括独立的 Pub 缓存、Android 的 Gradle 缓存以及已下载的原生 SQLite 库副本和相应哈希值。 清理构建后会恢复已下载的 SQLite 文件，并重新编译生成输出。 如需更改缓存位置，请在两个命令中都指定 `--cache-dir /path/to/cache`。

各步骤应在同一台机器上进行，并保留缓存、检出的代码、`tools/.dart_tool` 和打包工具的依赖。 Flutter 和原生 SDK 的组件以及工具缓存仍保留在安装位置。 构建 Apple 平台版本还需要准备好的 CocoaPods 或 Swift 包依赖。 请按示例直接调用 Dart 脚本，以免 Dart 在离线阶段自动解析打包工具的依赖。

离线构建使用 Pub 的 `--offline --enforce-lockfile` 和 Gradle 的离线模式。
准备好的输入文件若缺失或被修改，构建就会失败。 如需检测 SDK 或原生构建工具发出的意外网络请求，请禁用网络并保留本机回环连接。 CI 在 Android、Linux 和 Web 构建中采用此方法。Windows 和 Apple 平台使用准备好的原生工具缓存离线解析依赖。

无论通过打包工具构建还是直接打包，CI 都使用 UTC 和 Git 提交时间戳。 如果没有原生 SDK 压缩包，Windows 和 Linux 的 ARM64 运行器会使用指定的 Flutter Git 标签。其他运行器使用稳定版 SDK 压缩包。 MSIX 打包复用已准备的 Windows 构建依赖。
即使有新任务排队，正在运行的发行版构建也会继续直至完成。

## 可复现构建

如需独立比较，请使用固定的源码时间戳和未签名的构建产物。

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` 会比较两次从干净环境开始的离线发行版构建及其便携式压缩包。
报告写入 `.offline-build/<platform>/reproducibility/`，发现差异时验证会失败。 `SOURCE_DATE_EPOCH`（或 `--source-date-epoch`）默认为 Git 提交时间戳。 如果源码包没有 Git 历史记录，请显式设置该值。

发行版 ZIP 和 tar.gz 文件中的条目经过排序，时间戳固定，并保留权限和符号链接。 Android 支持在没有签名密钥的情况下使用 `--unsigned`。macOS 也可禁用签名。 签名、安装程序、应用商店软件包和上游 SQLite 二进制文件需单独验证。 比较成功仅适用于该主机上用同一份检出代码完成的这两次构建。

## 网页版离线加载

打包工具会在每次 Web 构建后生成一个由应用管理的 Service Worker。 它会缓存本地渲染器和应用资源，包括 SQLite 的 Wasm 文件。
手动构建 Flutter 网页版时，请在部署前生成该文件。

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

构建网页版每夜版时，请先将 `app/web_nightly/` 复制到 `app/web/` 并覆盖同名文件，然后传入 `--dart-define=flavor=nightly`。 Docker 和 Web 部署工作流会自动完成这些操作。 在支持 Service Worker 的浏览器中通过 HTTPS 或 localhost 成功在线访问一次后，即可离线加载。
