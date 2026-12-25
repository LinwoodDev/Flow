---
title: "직접 빌드하기"
---

1. Git과 `app/pubspec.yaml` 파일에 지정된 버전의 Flutter를 설치하세요.
2. 저장소를 복제하고 `app` 디렉터리로 이동하세요.
3. Flutter로 앱을 컴파일하세요.
   * `flutter build apk --flavor production`
   * `flutter build appbundle --flavor production`
   * `flutter build web --wasm --release --no-web-resources-cdn`
   * `flutter build linux --flavor production`
   * `flutter build windows --flavor production`
   * `flutter build macos --release`
   * `flutter build ios --release --no-codesign`
4. 컴파일한 파일은 `app/build/` 경로에 있습니다.

## 오프라인 빌드

공통 패키징 도구는 온라인으로 종속 항목을 준비하는 단계와 로컬 종속 항목으로 빌드하는 단계를 분리합니다. 저장소 최상위 디렉터리에서 다음 명령을 실행하세요.

```sh
# Network access is needed, including for an initial release build.
dart pub get -C tools --enforce-lockfile
dart tools/build_offline.dart prepare --platform linux --flavor production

# Disable networking, keeping loopback available for local build tools.
dart tools/build_offline.dart build --platform linux
```

지정된 버전의 Flutter SDK와 대상 플랫폼의 네이티브 도구를 설치하세요.

| `--platform` | 빌드 호스트 | 추가 요구 사항 | `app/build/` 아래의 출력 경로 |
| --- | --- | --- | --- |
| `android` | Linux, Windows 또는 macOS | Java 및 라이선스에 동의한 Android SDK | `app/outputs/flutter-apk/app-<flavor>-release.apk` |
| `linux` | Linux | CMake, Ninja, Clang 및 GTK, libsecret, libjsoncpp 개발 라이브러리 | `linux/<arch>/<flavor>/release/bundle/` |
| `windows` | Windows | ATL을 포함한 Visual Studio의 Flutter 데스크톱 빌드 도구 | `windows/<arch>/<flavor>/runner/Release/` |
| `macos` | macOS | Xcode 및 프로젝트의 Apple 플랫폼 종속 항목 관리 도구 | `macos/Build/Products/Release/flow.app` |
| `ios` | macOS | Xcode 및 프로젝트의 Apple 플랫폼 종속 항목 관리 도구 | `ios/iphoneos/Runner.app`(서명되지 않음) |
| `web` | Linux, Windows 또는 macOS | Flutter 웹 도구 모음 | `web/`(생성된 오프라인 서비스 워커 포함) |

`--platform` 옵션을 생략하면 호스트 운영체제가 기본값으로 사용됩니다. 기본 빌드 변형은 `production`입니다. 나이틀리 빌드에는 `--flavor nightly` 옵션을 사용하세요. 빌드 명령은 준비 단계에서 지정한 빌드 변형, 아키텍처와 추가 `--dart-define=KEY=VALUE` 값을 기억합니다.
이 값이나 잠금 파일, 빌드 설정을 변경하면 준비 단계를 다시 실행해야 합니다.
빌드 명령은 `--analyze-size` 및 `--code-size-directory` 옵션도 지원합니다.

Android는 기본적으로 ARMv7, ARM64, x86_64를 포함합니다. 빌드 크기를 줄이려면 `--target-platform android-arm64` 옵션을 사용하세요. Linux와 Windows는 기본적으로 호스트 아키텍처를 사용합니다. Linux는 `--target-platform linux-arm64`처럼 일치하는 대상을 명시적으로 지정할 수도 있습니다. macOS는 Intel과 Apple Silicon 대상을 모두 준비하며, iOS는 코드 서명 없이 ARM64 기기용으로 빌드합니다.

종속 항목은 `.offline-build/<platform>` 경로에 저장됩니다. 별도 Pub 캐시, Android의 Gradle 캐시, 내려받은 네이티브 SQLite 라이브러리의 해시가 포함된 사본이 여기에 해당합니다. 클린 빌드 시 내려받은 SQLite 파일은 복원하고 컴파일 결과물은 다시 만듭니다. 캐시 위치를 변경하려면 두 명령 모두에 `--cache-dir /path/to/cache` 옵션을 지정하세요.

단계 사이에 캐시, 체크아웃한 소스, `tools/.dart_tool` 디렉터리, 패키징 도구의 종속 항목을 같은 컴퓨터에 유지하세요. Flutter 및 네이티브 SDK 구성 요소와 도구 캐시는 설치된 위치에 남습니다. Apple 빌드에는 미리 준비한 CocoaPods 또는 Swift 패키지 종속 항목도 필요합니다. 오프라인 단계에서 Dart가 도구의 종속 항목을 자동으로 확인하지 않도록 예시대로 Dart 스크립트를 직접 실행하세요.

오프라인 빌드는 Pub의 `--offline --enforce-lockfile` 옵션과 Gradle 오프라인 모드를 사용합니다.
준비한 입력 파일이 누락되거나 수정되면 빌드가 실패합니다. SDK나 네이티브 빌드 도구의 예상치 못한 네트워크 요청을 감지하려면 루프백만 허용하고 네트워크를 끄세요. CI에서는 Android, Linux, 웹에 이 방식을 사용합니다. Windows와 Apple 빌드는 준비된 네이티브 도구 캐시로 오프라인에서 종속 항목을 확인합니다.

도구를 이용한 빌드와 직접 패키징 모두 CI에서 UTC와 Git 커밋 타임스탬프를 사용합니다. Windows 및 Linux ARM64 러너는 네이티브 SDK 압축 파일이 없으면 지정된 Flutter Git 태그를 사용합니다. 나머지 러너는 안정 버전 SDK 압축 파일을 사용합니다. MSIX 패키징은 준비된 Windows 빌드 종속 항목을 그대로 사용합니다.
다른 실행 작업이 대기열에 추가되어도 진행 중인 릴리스 빌드는 끝까지 실행됩니다.

## 재현 가능한 빌드

독립적인 비교에는 고정된 소스 타임스탬프와 서명하지 않은 결과물을 사용하세요.

```sh
dart tools/build_offline.dart prepare --platform linux --flavor production --unsigned
dart tools/build_offline.dart verify --platform linux
```

`verify` 명령은 깨끗한 환경에서 오프라인으로 두 번 빌드한 릴리스 결과물과 각각의 휴대용 압축 파일을 비교합니다.
보고서는 `.offline-build/<platform>/reproducibility/` 경로에 저장되며 차이가 있으면 검증이 실패합니다. `SOURCE_DATE_EPOCH` 또는 `--source-date-epoch`의 기본값은 Git 커밋 타임스탬프입니다. Git 기록이 없는 소스 압축 파일은 값을 직접 지정하세요.

릴리스 ZIP 및 tar.gz 파일은 항목을 정렬하고 타임스탬프를 고정하며 권한과 심볼릭 링크를 유지합니다. Android는 서명 키 없이 `--unsigned` 옵션을 지원하며 macOS에서도 서명을 끌 수 있습니다. 서명, 설치 프로그램, 스토어 패키지, 업스트림 SQLite 바이너리는 별도로 검증해야 합니다. 비교 결과는 해당 호스트와 체크아웃한 소스에서 진행한 두 빌드에만 적용됩니다.

## 웹 오프라인 로딩

도구는 웹 빌드가 끝날 때마다 앱이 관리하는 서비스 워커를 생성합니다. 이 서비스 워커는 로컬 렌더러와 SQLite의 Wasm 파일을 포함한 앱 리소스를 캐시합니다.
Flutter 웹 빌드를 수동으로 진행할 때는 배포 전에 서비스 워커를 생성하세요.

```sh
dart pub get -C tools --enforce-lockfile
cd app
flutter build web --wasm --release --no-web-resources-cdn
dart ../tools/build_web_service_worker.dart
```

웹 나이틀리 빌드는 먼저 `app/web_nightly/` 내용을 `app/web/` 경로에 덮어쓰고 `--dart-define=flavor=nightly` 옵션을 전달하세요. Docker와 웹 배포 워크플로에서는 이 작업이 자동으로 처리됩니다. 서비스 워커를 지원하는 브라우저에서 HTTPS 또는 localhost로 한 번 온라인 접속에 성공하면 오프라인으로 불러올 수 있습니다.
