---
title: "自行建置"
---

1. 安裝 Git 和 `app/pubspec.yaml` 中指定版本的 Flutter。
2. 複製存放庫並進入 `app` 目錄。
3. 使用 Flutter 編譯應用程式。
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. 編譯後的檔案位於 `app/build/` 中。

## 離線建置

共用封裝工具將連線準備相依套件和使用本機套件建置分為兩個步驟。 請在存放庫根目錄執行下列指令。

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

安裝指定版本的 Flutter SDK 和目標平台的原生工具。

| `--platform` | 建置主機 | 其他需求 | `app/build/` 下的輸出 |
| --- | --- | --- | --- |
| `android` | Linux、Windows 或 macOS | Java 和已接受授權條款的 Android SDK | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake、Ninja、Clang 以及 GTK、libsecret 和 libjsoncpp 的開發函式庫 | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | Visual Studio 中用來建置 Flutter 桌面應用程式的工具，包含 ATL | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode 和專案使用的 Apple 平台相依套件管理工具 | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode 和專案使用的 Apple 平台相依套件管理工具 | `ios/iphoneos/Runner.app`（未簽署） |
| `web` | Linux、Windows 或 macOS | Flutter 的 Web 工具鏈 | `web/`，包含產生的離線 Service Worker |

省略 `--platform` 時，預設使用主機作業系統。 建置變體預設為 `production`。每夜建置版請使用 `--flavor nightly`。 建置指令會記住準備階段指定的變體、架構和額外的 `--dart-define=KEY=VALUE` 值。
變更這些選項、鎖定檔或建置設定後，必須重新執行準備步驟。
建置指令也支援 `--analyze-size` 和 `--code-size-directory`。

Android 版預設包含 ARMv7、ARM64 和 x86_64。 使用 `--target-platform android-arm64` 可縮小建置成品的體積。 Linux 和 Windows 預設使用主機架構。Linux 也允許明確指定符合主機架構的目標，例如 `--target-platform linux-arm64`。 macOS 同時準備 Intel 和 Apple 晶片兩種目標。iOS 針對 ARM64 裝置建置，不進行程式碼簽署。

相依套件存放於 `.offline-build/<platform>`，包括獨立的 Pub 快取、Android 的 Gradle 快取，以及已下載的原生 SQLite 函式庫副本和對應的雜湊值。 清除建置後會還原已下載的 SQLite 檔案，並重新編譯產生輸出。 若要變更快取位置，請在兩個指令中都指定 `--cache-dir /path/to/cache`。

各步驟應在同一台電腦執行，並保留快取、簽出的程式碼、`tools/.dart_tool` 和封裝工具的相依套件。 Flutter 和原生 SDK 的元件以及工具快取會保留在安裝位置。 建置 Apple 平台版本還需要事先備妥的 CocoaPods 或 Swift 相依套件。 請依範例直接執行 Dart 指令碼，以免 Dart 在離線階段自動解析封裝工具的相依性。

離線建置使用 Pub 的 `--offline --enforce-lockfile` 和 Gradle 的離線模式。
如果準備好的輸入檔遺失或遭到修改，建置就會失敗。 若要偵測 SDK 或原生建置工具發出的非預期網路要求，請停用網路並允許本機回送連線。 CI 在 Android、Linux 和 Web 建置中採用此方式。Windows 和 Apple 平台使用備妥的原生工具快取離線解析相依性。

無論是透過封裝工具建置或直接封裝，CI 都使用 UTC 和 Git 提交時間戳記。 如果沒有原生 SDK 壓縮檔，Windows 和 Linux 的 ARM64 執行器會使用指定的 Flutter Git 標籤。其他執行器使用穩定版 SDK 壓縮檔。 MSIX 封裝會沿用已備妥的 Windows 建置相依套件。
即使有新工作排入佇列，進行中的發行版建置也會繼續執行到完成。

## 可重現建置

若要獨立比較，請使用固定的原始碼時間戳記和未簽署的建置成品。

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` 會比較兩次從乾淨環境開始的離線發行版建置及其可攜式壓縮檔。
報告會寫入 `.offline-build/<platform>/reproducibility/`，發現差異時驗證就會失敗。 `SOURCE_DATE_EPOCH`（或 `--source-date-epoch`）預設為 Git 提交時間戳記。 如果原始碼封存檔沒有 Git 歷程記錄，請明確設定這個值。

發行版 ZIP 和 tar.gz 檔案中的項目會經過排序，時間戳記固定，並保留權限和符號連結。 Android 支援在沒有簽署金鑰的情況下使用 `--unsigned`。macOS 也可以停用簽署。 簽署、安裝程式、商店套件和上游 SQLite 二進位檔須分別驗證。 比較成功的結果僅適用於該主機上使用同一份簽出程式碼完成的這兩次建置。

## 網頁版離線載入

封裝工具會在每次 Web 建置後產生由應用程式管理的 Service Worker。 它會快取本機算繪器和應用程式資源，包括 SQLite 的 Wasm 檔案。
手動建置 Flutter 網頁版時，請在部署前產生該檔案。

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

建置網頁版每夜建置版時，請先將 `app/web_nightly/` 複製到 `app/web/` 並覆寫同名檔案，然後傳入 `--dart-define=flavor=nightly`。 Docker 和 Web 部署工作流程會自動完成這些操作。 在支援 Service Worker 的瀏覽器中，透過 HTTPS 或 localhost 成功連線瀏覽一次後，即可離線載入。
